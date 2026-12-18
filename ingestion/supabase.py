import os
import pandas as pd
import psycopg2
from dotenv import load_dotenv

from ingestion.utils import (
    get_databricks_client,
    get_dest_s3_client,
    get_utc_run_context,
    publish_dataset,
)

load_dotenv()

SUPABASE_SCHEMA = os.getenv("SUPABASE_SCHEMA", "cde_capstone_project")

SUPABASE_TABLES = [
    "users",
    "restaurants",
    "orders",
    "order_items",
    "payments",
    "couriers",
]


def get_supabase_connection():
    """Open an SSL-encrypted connection to the Supabase PostgreSQL pooler."""
    return psycopg2.connect(
        host=os.environ["SUPABASE_HOST"],
        port=int(os.getenv("SUPABASE_PORT", 6543)),
        dbname=os.getenv("SUPABASE_DB", "postgres"),
        user=os.environ["SUPABASE_USER"],
        password=os.environ["SUPABASE_PASSWORD"],
        sslmode="require",
        connect_timeout=15,
    )


def run_supabase_ingestion() -> None:
    ingestion_date, extracted_at = get_utc_run_context()
    s3_client = get_dest_s3_client()
    w = get_databricks_client()

    print(f"=== Supabase Ingestion Started (schema={SUPABASE_SCHEMA}, ingestion_date={ingestion_date}) ===\n")

    conn = get_supabase_connection()
    try:
        for table in SUPABASE_TABLES:
            print(f"[{table}] Extracting {SUPABASE_SCHEMA}.{table}...")
            df = pd.read_sql_query(f'SELECT * FROM "{SUPABASE_SCHEMA}"."{table}";', conn)

            publish_dataset(
                s3_client=s3_client,
                w=w,
                source_name="supabase",
                entity_name=table,
                df=df,
                ingestion_date=ingestion_date,
                extracted_at=extracted_at,
            )
            print()
    finally:
        conn.close()

    print("=== Supabase Ingestion Complete ===")


if __name__ == "__main__":
    run_supabase_ingestion()