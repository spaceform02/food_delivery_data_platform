{% macro create_raw_views() %}
  {% set views = [
    ('cdebite_prod.raw.users', '/Volumes/cdebite_prod/raw/prod_volume/supabase/users/'),
    ('cdebite_prod.raw.restaurants', '/Volumes/cdebite_prod/raw/prod_volume/supabase/restaurants/'),
    ('cdebite_prod.raw.orders', '/Volumes/cdebite_prod/raw/prod_volume/supabase/orders/'),
    ('cdebite_prod.raw.order_items', '/Volumes/cdebite_prod/raw/prod_volume/supabase/order_items/'),
    ('cdebite_prod.raw.payments', '/Volumes/cdebite_prod/raw/prod_volume/supabase/payments/'),
    ('cdebite_prod.raw.couriers', '/Volumes/cdebite_prod/raw/prod_volume/supabase/couriers/'),
    ('cdebite_prod.raw.app_events', '/Volumes/cdebite_prod/raw/prod_volume/s3/app_events/'),
    ('cdebite_prod.raw.driver_gps_pings', '/Volumes/cdebite_prod/raw/prod_volume/s3/driver_gps_pings/'),
    ('cdebite_prod.raw.courier_shifts_incentives', '/Volumes/cdebite_prod/raw/prod_volume/gsheets/courier_shifts_incentives/'),
    ('cdebite_prod.raw.support_refunds_disputes', '/Volumes/cdebite_prod/raw/prod_volume/gsheets/support_refunds_disputes/'),
    ('cdebite_prod.raw.restaurant_commission_contracts', '/Volumes/cdebite_prod/raw/prod_volume/gsheets/restaurant_commission_contracts/'),
    ('cdebite_prod.raw.marketing_campaigns_promos', '/Volumes/cdebite_prod/raw/prod_volume/gsheets/marketing_campaigns_promos/')
  ] %}

  {% for view_name, path in views %}
    {% set sql %}
      CREATE OR REPLACE VIEW {{ view_name }} AS
      SELECT * FROM read_files('{{ path }}', format => 'parquet')
    {% endset %}
    {% do run_query(sql) %}
  {% endfor %}
{% endmacro %}
