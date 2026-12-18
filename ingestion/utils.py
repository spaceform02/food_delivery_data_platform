import io
import os
from datetime import datetime, timezone
import boto3
import pandas as pd
from databricks.sdk import WorkspaceClient
from dotenv import load_dotenv

load_dotenv()


def get_utc_run_context() -> tuple[str, datetime]:
    """Return (ingestion_date 'YYYY-MM-DD', extracted_at UTC timestamp)."""
    now = datetime.now(timezone.utc)
    return now.strftime("%Y-%m-%d"), now


def get_dest_s3_client():
    """Return a boto3 S3 client pointed at your central raw storage bucket."""
    session = boto3.Session(
        profile_name=os.getenv("DEST_AWS_PROFILE", "personal"),
        region_name=os.getenv("DEST_AWS_REGION", "eu-north-1"),
    )
    return session.client("s3")


def get_databricks_client() -> WorkspaceClient:
    """Return an authenticated Databricks WorkspaceClient."""
    host = os.environ["DATABRICKS_HOST"].strip()
    if not host.startswith("https://"):
        host = f"https://{host}"

    return WorkspaceClient(
        host=host,
        token=os.environ["DATABRICKS_PAT_TOKEN"].strip(),
    )


def get_target_volume_base() -> str:
    """Return the central Databricks Managed Volume path."""
    return os.environ["DATABRICKS_VOLUME_BASE"].rstrip("/")


def dataframe_to_parquet_bytes(df: pd.DataFrame, extracted_at: datetime) -> bytes:
    """Normalize timestamps, attach audit metadata, and serialize DataFrame to Snappy Parquet."""
    df = df.copy()
    df["_extracted_at"] = extracted_at.replace(tzinfo=None)

    # Convert timezone-aware datetimes to UTC naive timestamps for Spark/Databricks SQL compatibility
    for col in df.select_dtypes(include=["datetimetz"]).columns:
        df[col] = df[col].dt.tz_convert("UTC").dt.tz_localize(None)

    # Ensure object/mixed columns serialize cleanly without PyArrow type errors
    for col in df.select_dtypes(include=["object"]).columns:
        df[col] = df[col].where(df[col].notna(), None)

    buffer = io.BytesIO()
    df.to_parquet(buffer, engine="pyarrow", compression="snappy", index=False)
    buffer.seek(0)
    return buffer.getvalue()


def publish_dataset(
    s3_client,
    w: WorkspaceClient,
    source_name: str,
    entity_name: str,
    df: pd.DataFrame,
    ingestion_date: str,
    extracted_at: datetime,
) -> None:
    """
    Convert a DataFrame to Parquet and write it to:
      1. s3://<DEST_S3_BUCKET>/raw/<source>/<entity>/ingestion_date=YYYY-MM-DD/<entity>.parquet
      2. <VOLUME_BASE>/<source>/<entity>/ingestion_date=YYYY-MM-DD/<entity>.parquet
    """
    parquet_bytes = dataframe_to_parquet_bytes(df, extracted_at)
    row_count = len(df)

    dest_bucket = os.environ["DEST_S3_BUCKET"]
    volume_base = get_target_volume_base()

    relative_path = f"{source_name}/{entity_name}/ingestion_date={ingestion_date}/{entity_name}.parquet"
    s3_key = f"raw/{relative_path}"
    volume_path = f"{volume_base}/{relative_path}"

    # 1. Upload to Personal S3 Central Raw Lake
    s3_client.put_object(
        Bucket=dest_bucket,
        Key=s3_key,
        Body=parquet_bytes,
        ContentType="application/octet-stream",
    )
    print(f"  [S3]        {row_count:>6,} rows -> s3://{dest_bucket}/{s3_key}")

    # 2. Sync to Databricks Unity Catalog Managed Volume
    w.files.upload(
        file_path=volume_path,
        contents=io.BytesIO(parquet_bytes),
        overwrite=True,
    )
    print(f"  [Databricks]{row_count:>6,} rows -> {volume_path}")