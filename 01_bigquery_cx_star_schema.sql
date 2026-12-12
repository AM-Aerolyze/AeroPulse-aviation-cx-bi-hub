-- ============================================================================
-- PROJECT: AeroPulse Aviation Customer Experience (CX) Data Product
-- LAYER:   Curated Data Mart (Star Schema & Self-Service Business Views)
-- ============================================================================

-- 1. DIMENSION TABLE: Flight Routes & Aircraft Operations
CREATE OR REPLACE TABLE `aeropulse-aviation-cx-bi-hub.cx_data_mart.dim_flight_operations`
PARTITION BY flight_date
CLUSTER BY region, origin, destination AS
SELECT
  flight_id,
  CAST(flight_date AS DATE) AS flight_date,
  EXTRACT(YEAR FROM CAST(flight_date AS DATE)) AS flight_year,
  EXTRACT(MONTH FROM CAST(flight_date AS DATE)) AS flight_month,
  FORMAT_DATE('%Y-%m', CAST(flight_date AS DATE)) AS year_month,
  origin,
  destination,
  CONCAT(origin, '-', destination) AS route_pair,
  region,
  aircraft_type,
  CAST(flight_duration_hrs AS FLOAT64) AS flight_duration_hrs,
  CAST(departure_delay_mins AS INT64) AS departure_delay_mins,
  delay_cause,
  CAST(is_irrops AS INT64) AS is_irrops,
  CASE
    WHEN departure_delay_mins < 15 THEN 'On-Time (<15m)'
    WHEN departure_delay_mins BETWEEN 15 AND 59 THEN 'Minor Delay (15-59m)'
    ELSE 'IRROPS Disruption (60m+)'
  END AS operational_status
FROM `aeropulse-aviation-cx-bi-hub.cx_raw_zone.raw_flight_operations`
WHERE flight_id IS NOT NULL;

-- 2. DIMENSION TABLE: Passenger Segments & Loyalty Profiles
CREATE OR REPLACE TABLE `aeropulse-aviation-cx-bi-hub.cx_data_mart.dim_passenger_profile`
CLUSTER BY cabin_class, loyalty_tier, travel_purpose AS
SELECT DISTINCT
  passenger_id,
  cabin_class,
  loyalty_tier,
  travel_purpose,
  CASE
    WHEN cabin_class IN ('Business', 'First') OR loyalty_tier IN ('Gold', 'Platinum') THEN 'High-Value / Premium'
    ELSE 'Core Mainstream'
  END AS customer_value_segment
FROM `aeropulse-aviation-cx-bi-hub.cx_raw_zone.raw_passenger_surveys`
WHERE passenger_id IS NOT NULL;

-- 3. FACT TABLE: End-to-End Passenger Journey & Touchpoint CX Metrics
CREATE OR REPLACE TABLE `aeropulse-aviation-cx-bi-hub.cx_data_mart.fact_passenger_journey`
PARTITION BY flight_date
CLUSTER BY region, cabin_class, is_irrops AS
SELECT
  s.journey_id,
  s.flight_id,
  f.flight_date,
  f.year_month,
  f.route_pair,
  f.region,
  f.aircraft_type,
  s.passenger_id,
  s.cabin_class,
  s.loyalty_tier,
  s.travel_purpose,
  f.departure_delay_mins,
  f.delay_cause,
  f.is_irrops,
  f.operational_status,
  -- Touchpoint CSAT Scores (1 to 5 scale)
  CAST(s.csat_digital_app AS INT64) AS csat_digital_app,
  CAST(s.csat_checkin_lounge AS INT64) AS csat_checkin_lounge,
  CAST(s.csat_boarding AS INT64) AS csat_boarding,
  CAST(s.csat_inflight_service AS INT64) AS csat_inflight_service,
  CAST(s.csat_baggage_arrival AS INT64) AS csat_baggage_arrival,
  -- Composite Journey CSAT & Friction Index
  ROUND((s.csat_digital_app + s.csat_checkin_lounge + s.csat_boarding + s.csat_inflight_service + s.csat_baggage_arrival) / 5.0, 2) AS composite_csat,
  ROUND(5.0 - ((s.csat_digital_app + s.csat_checkin_lounge + s.csat_boarding + s.csat_inflight_service + s.csat_baggage_arrival) / 5.0), 2) AS customer_friction_index,
  -- Net Promoter Score (NPS) Classification
  CAST(s.nps_score AS INT64) AS nps_score,
  CASE
    WHEN s.nps_score >= 9 THEN 'Promoter'
    WHEN s.nps_score BETWEEN 7 AND 8 THEN 'Passive'
    ELSE 'Detractor'
  END AS nps_category,
  CASE
    WHEN s.nps_score >= 9 THEN 100
    WHEN s.nps_score BETWEEN 7 AND 8 THEN 0
    ELSE -100
  END AS nps_contribution_score
FROM `aeropulse-aviation-cx-bi-hub.cx_raw_zone.raw_passenger_surveys` s
INNER JOIN `aeropulse-aviation-cx-bi-hub.cx_data_mart.dim_flight_operations` f
  ON s.flight_id = f.flight_id;

-- 4. SELF-SERVICE DATA PRODUCT VIEW: IRROPS A/B Recovery Experiment
CREATE OR REPLACE VIEW `aeropulse-aviation-cx-bi-hub.cx_data_mart.vw_irrops_ab_experiment_results` AS
SELECT
  ab.experiment_id,
  ab.experiment_group,
  j.region,
  j.cabin_class,
  j.loyalty_tier,
  j.delay_cause,
  COUNT(ab.journey_id) AS sample_size,
  ROUND(AVG(j.nps_score), 2) AS pre_recovery_avg_nps_rating,
  ROUND(AVG(ab.post_recovery_nps), 2) AS post_recovery_avg_nps_rating,
  ROUND(AVG(ab.post_recovery_nps - j.nps_score), 2) AS net_nps_rating_lift,
  ROUND(AVG(ab.repeat_booking_90d) * 100, 2) AS repeat_booking_rate_pct
FROM `aeropulse-aviation-cx-bi-hub.cx_raw_zone.raw_irrops_ab_experiment` ab
INNER JOIN `aeropulse-aviation-cx-bi-hub.cx_data_mart.fact_passenger_journey` j
  ON ab.journey_id = j.journey_id
GROUP BY 1, 2, 3, 4, 5, 6;

-- 5. SELF-SERVICE DATA PRODUCT VIEW: Executive Route & Touchpoint Scorecard
CREATE OR REPLACE VIEW `aeropulse-aviation-cx-bi-hub.cx_data_mart.vw_cx_executive_scorecard` AS
SELECT
  year_month,
  region,
  route_pair,
  cabin_class,
  loyalty_tier,
  operational_status,
  COUNT(journey_id) AS total_passengers,
  ROUND(AVG(departure_delay_mins), 1) AS avg_delay_mins,
  ROUND(AVG(composite_csat), 2) AS avg_composite_csat,
  ROUND(AVG(customer_friction_index), 2) AS avg_friction_index,
  ROUND(AVG(csat_digital_app), 2) AS avg_csat_digital,
  ROUND(AVG(csat_checkin_lounge), 2) AS avg_csat_checkin,
  ROUND(AVG(csat_boarding), 2) AS avg_csat_boarding,
  ROUND(AVG(csat_inflight_service), 2) AS avg_csat_inflight,
  ROUND(AVG(csat_baggage_arrival), 2) AS avg_csat_baggage,
  ROUND(AVG(nps_contribution_score), 1) AS net_promoter_score
FROM `aeropulse-aviation-cx-bi-hub.cx_data_mart.fact_passenger_journey`
GROUP BY 1, 2, 3, 4, 5, 6;
