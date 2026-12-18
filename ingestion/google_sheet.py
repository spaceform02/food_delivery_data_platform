import os
import re
import gspread
import pandas as pd
from dotenv import load_dotenv
from google.oauth2.service_account import Credentials

from ingestion.utils import (
    get_databricks_client,
    get_dest_s3_client,
    get_utc_run_context,
    publish_dataset,
)

load_dotenv()

SCOPES = ["https://www.googleapis.com/auth/spreadsheets.readonly"]

# Map logical entity name -> .env variable holding the Google Sheet ID
SHEETS_CONFIG = {
    "courier_shifts_incentives": "SHEET_ID_COURIER_SHIFTS",
    "support_refunds_disputes": "SHEET_ID_SUPPORT_REFUNDS",
    "restaurant_commission_contracts": "SHEET_ID_RESTAURANT_CONTRACTS",
    "marketing_campaigns_promos": "SHEET_ID_MARKETING_PROMOS",
}


def get_gspread_client() -> gspread.Client:
    """Authenticate with Google Sheets API using the GCP Service Account JSON."""
    creds_path = os.environ["GOOGLE_APPLICATION_CREDENTIALS"].strip()
    if not os.path.exists(creds_path):
        raise FileNotFoundError(
            f"GCP service account file not found at: {creds_path}"
        )
    credentials = Credentials.from_service_account_file(creds_path, scopes=SCOPES)
    return gspread.authorize(credentials)


def sanitize_identifier(name: str) -> str:
    """Convert arbitrary sheet/column titles into clean lowercase snake_case."""
    cleaned = re.sub(r"[^a-zA-Z0-9]+", "_", name.strip().lower()).strip("_")
    return cleaned or "unnamed"


def worksheet_to_dataframe(
    worksheet: gspread.Worksheet, sheet_id: str
) -> pd.DataFrame:
    """Extract all rows from a worksheet into a cleaned pandas DataFrame."""
    raw_values = worksheet.get_all_values()
    if len(raw_values) < 2:
        return pd.DataFrame()

    raw_headers = raw_values[0]
    rows = raw_values[1:]

    # Build unique, snake_case column names (ignoring trailing blank header columns)
    valid_indices: list[int] = []
    headers: list[str] = []
    seen: dict[str, int] = {}

    for idx, col in enumerate(raw_headers):
        if not col.strip():
            continue
        base_name = sanitize_identifier(col)
        if base_name in seen:
            seen[base_name] += 1
            col_name = f"{base_name}_{seen[base_name]}"
        else:
            seen[base_name] = 0
            col_name = base_name
        valid_indices.append(idx)
        headers.append(col_name)

    filtered_rows = [
        [row[i].strip() if i < len(row) else "" for i in valid_indices]
        for row in rows
    ]

    df = pd.DataFrame(filtered_rows, columns=headers)

    # Replace empty strings with None and drop completely blank rows
    df = df.replace({"": None})
    df = df.dropna(how="all").reset_index(drop=True)

    return df


def run_gsheets_ingestion() -> None:
    ingestion_date, extracted_at = get_utc_run_context()
    gc = get_gspread_client()
    dest_s3 = get_dest_s3_client()
    w = get_databricks_client()

    print(f"=== Google Sheets Ingestion Started (ingestion_date={ingestion_date}) ===\n")

    for entity_base, env_var in SHEETS_CONFIG.items():
        sheet_id = os.environ[env_var].strip()
        spreadsheet = gc.open_by_key(sheet_id)
        worksheets = spreadsheet.worksheets()

        print(f"[{entity_base}] Opened '{spreadsheet.title}' ({len(worksheets)} tab(s))...")

        for ws in worksheets:
            df = worksheet_to_dataframe(ws, sheet_id)
            if df.empty:
                print(f"  - Skipping empty tab: '{ws.title}'")
                continue

            entity_name = (
                entity_base
                if len(worksheets) == 1
                else f"{entity_base}_{sanitize_identifier(ws.title)}"
            )

            publish_dataset(
                s3_client=dest_s3,
                w=w,
                source_name="gsheets",
                entity_name=entity_name,
                df=df,
                ingestion_date=ingestion_date,
                extracted_at=extracted_at,
            )
        print()

    print("=== Google Sheets Ingestion Complete ===")


if __name__ == "__main__":
    run_gsheets_ingestion()