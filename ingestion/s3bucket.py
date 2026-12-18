import io
import os
import re
from collections import defaultdict
from pathlib import PurePosixPath
import boto3
import pandas as pd
from dotenv import load_dotenv

from ingestion.utils import (
    get_databricks_client,
    get_dest_s3_client,
    get_utc_run_context,
    publish_dataset,
)

load_dotenv()

SUPPORTED_EXTENSIONS = {".json", ".jsonl", ".ndjson", ".csv", ".parquet"}


def get_source_s3_client():
    """Return a boto3 S3 client pointed at the bootcamp source AWS account."""
    session = boto3.Session(
        profile_name=os.getenv("SOURCE_AWS_PROFILE", "default"),
        region_name=os.getenv("SOURCE_AWS_REGION", "eu-central-1"),
    )
    return session.client("s3")


def list_source_objects(s3_client, bucket: str, prefix: str = "") -> list[str]:
    """List all non-empty supported data files in the source S3 bucket."""
    paginator = s3_client.get_paginator("list_objects_v2")
    keys: list[str] = []

    for page in paginator.paginate(Bucket=bucket, Prefix=prefix):
        for obj in page.get("Contents", []):
            key = obj["Key"]
            size = obj["Size"]
            if key.endswith("/") or size == 0:
                continue

            ext = PurePosixPath(key).suffix.lower()
            if ext in SUPPORTED_EXTENSIONS:
                keys.append(key)

    return keys


def infer_entity_name(key: str, prefix: str = "") -> str:
    """
    Derive a clean entity name from an S3 key:
      - 'logs/delivery_events/2026-12-14.json' -> 'delivery_events'
      - 'delivery_events/part-000.parquet'     -> 'delivery_events'
      - 'delivery_events.csv'                  -> 'delivery_events'
    """
    trimmed = key[len(prefix) :].lstrip("/") if prefix and key.startswith(prefix) else key
    parts = [p for p in trimmed.split("/") if p]

    # Ignore Hive-style partition folders like 'ingestion_date=2026-12-14' or 'dt=...'
    non_partition_parts = [p for p in parts if "=" not in p]

    if len(non_partition_parts) >= 2:
        # Use the immediate parent folder name (e.g., 'delivery_events')
        raw_name = non_partition_parts[-2]
    else:
        # Root-level file: use filename without extension
        raw_name = PurePosixPath(non_partition_parts[0]).stem

    return raw_name.lower().replace("-", "_").replace(" ", "_")


def read_s3_object_to_df(s3_client, bucket: str, key: str) -> pd.DataFrame:
    """Download an S3 object into memory and parse it into a pandas DataFrame."""
    response = s3_client.get_object(Bucket=bucket, Key=key)
    raw_bytes = response["Body"].read()
    buffer = io.BytesIO(raw_bytes)
    ext = PurePosixPath(key).suffix.lower()

    if ext == ".parquet":
        df = pd.read_parquet(buffer, engine="pyarrow")
    elif ext == ".csv":
        df = pd.read_csv(buffer)
    elif ext in {".jsonl", ".ndjson"}:
        df = pd.read_json(buffer, lines=True)
    elif ext == ".json":
        try:
            df = pd.read_json(buffer)
        except ValueError:
            buffer.seek(0)
            df = pd.read_json(buffer, lines=True)
    else:
        raise ValueError(f"Unsupported file extension for key: {key}")

    # Extract Hive partition date (year=YYYY/month=MM/day=DD) from the S3 key
    match = re.search(r"year=(\d{4})/month=(\d{2})/day=(\d{2})", key)
    if match:
        df["partition_date"] = f"{match.group(1)}-{match.group(2)}-{match.group(3)}"

    return df


def run_s3_ingestion() -> None:
    ingestion_date, extracted_at = get_utc_run_context()
    source_s3 = get_source_s3_client()
    dest_s3 = get_dest_s3_client()
    w = get_databricks_client()

    source_bucket = os.environ["SOURCE_S3_BUCKET"].strip()
    source_prefix = os.getenv("SOURCE_S3_PREFIX", "").strip()

    print(
        f"=== AWS S3 Source Ingestion Started "
        f"(bucket={source_bucket}, ingestion_date={ingestion_date}) ===\n"
    )

    keys = list_source_objects(source_s3, source_bucket, prefix=source_prefix)
    if not keys:
        print(f"No supported files found in s3://{source_bucket}/{source_prefix}")
        return

    # Group source files by logical entity name
    entity_files: dict[str, list[str]] = defaultdict(list)
    for key in keys:
        entity = infer_entity_name(key, prefix=source_prefix)
        entity_files[entity].append(key)

    for entity_name, object_keys in sorted(entity_files.items()):
        print(f"[{entity_name}] Reading {len(object_keys)} file(s) from s3://{source_bucket}...")
        dfs = [read_s3_object_to_df(source_s3, source_bucket, k) for k in object_keys]
        combined_df = pd.concat(dfs, ignore_index=True)

        publish_dataset(
            s3_client=dest_s3,
            w=w,
            source_name="s3",
            entity_name=entity_name,
            df=combined_df,
            ingestion_date=ingestion_date,
            extracted_at=extracted_at,
        )
        print()

    print("=== AWS S3 Source Ingestion Complete ===")


if __name__ == "__main__":
    run_s3_ingestion()