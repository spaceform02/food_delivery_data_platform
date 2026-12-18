-- 1. Supabase PostgreSQL Raw Views
CREATE OR REPLACE VIEW cdebite_prod.raw.users AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/supabase/users/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.restaurants AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/supabase/restaurants/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.orders AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/supabase/orders/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.order_items AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/supabase/order_items/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.payments AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/supabase/payments/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.couriers AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/supabase/couriers/', format => 'parquet');

-- 2. AWS S3 Event Raw Views
CREATE OR REPLACE VIEW cdebite_prod.raw.app_events AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/s3/app_events/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.driver_gps_pings AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/s3/driver_gps_pings/', format => 'parquet');

-- 3. Google Sheets Raw Views
CREATE OR REPLACE VIEW cdebite_prod.raw.courier_shifts_incentives AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/gsheets/courier_shifts_incentives/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.support_refunds_disputes AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/gsheets/support_refunds_disputes/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.restaurant_commission_contracts AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/gsheets/restaurant_commission_contracts/', format => 'parquet');

CREATE OR REPLACE VIEW cdebite_prod.raw.marketing_campaigns_promos AS
SELECT * FROM read_files('/Volumes/cdebite_prod/raw/prod_volume/gsheets/marketing_campaigns_promos/', format => 'parquet');