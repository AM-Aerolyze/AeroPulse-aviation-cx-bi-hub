-- ============================================================================
-- PROJECT: AeroPulse Aviation Customer Experience (CX) Data Product
-- MODULE:  IRROPS Proactive Recovery A/B Test & Statistical Significance Audit
-- ============================================================================

WITH experiment_stats AS (
  SELECT
    ab.experiment_group,
    COUNT(ab.journey_id) AS n,
    AVG(ab.post_recovery_nps) AS mean_nps,
    VAR_SAMP(ab.post_recovery_nps) AS var_nps,
    AVG(ab.repeat_booking_90d) AS rebook_rate,
    VAR_SAMP(ab.repeat_booking_90d) AS var_rebook
  FROM `aeropulse-aviation-cx-bi-hub.cx_raw_zone.raw_irrops_ab_experiment` ab
  GROUP BY ab.experiment_group
),
pivoted AS (
  SELECT
    MAX(IF(experiment_group = 'Treatment_Proactive_Recovery', n, NULL)) AS n_treat,
    MAX(IF(experiment_group = 'Control_Standard', n, NULL)) AS n_ctrl,
    MAX(IF(experiment_group = 'Treatment_Proactive_Recovery', mean_nps, NULL)) AS nps_treat,
    MAX(IF(experiment_group = 'Control_Standard', mean_nps, NULL)) AS nps_ctrl,
    MAX(IF(experiment_group = 'Treatment_Proactive_Recovery', var_nps, NULL)) AS var_nps_treat,
    MAX(IF(experiment_group = 'Control_Standard', var_nps, NULL)) AS var_nps_ctrl,
    MAX(IF(experiment_group = 'Treatment_Proactive_Recovery', rebook_rate, NULL)) AS rebook_treat,
    MAX(IF(experiment_group = 'Control_Standard', rebook_rate, NULL)) AS rebook_ctrl,
    MAX(IF(experiment_group = 'Treatment_Proactive_Recovery', var_rebook, NULL)) AS var_rebook_treat,
    MAX(IF(experiment_group = 'Control_Standard', var_rebook, NULL)) AS var_rebook_ctrl
  FROM experiment_stats
)
SELECT
  n_treat AS treatment_sample_size,
  n_ctrl AS control_sample_size,
  ROUND(nps_ctrl, 2) AS control_avg_nps_rating,
  ROUND(nps_treat, 2) AS treatment_avg_nps_rating,
  ROUND(nps_treat - nps_ctrl, 2) AS absolute_nps_lift,
  -- Two-Sample Z-Score for NPS Rating Lift (> 1.96 = 95% Statistically Significant)
  ROUND((nps_treat - nps_ctrl) / SQRT((var_nps_treat / n_treat) + (var_nps_ctrl / n_ctrl)), 2) AS nps_z_score,
  ROUND(rebook_ctrl * 100, 2) AS control_90d_rebook_pct,
  ROUND(rebook_treat * 100, 2) AS treatment_90d_rebook_pct,
  ROUND((rebook_treat - rebook_ctrl) * 100, 2) AS rebook_lift_pct_pts,
  -- Two-Sample Z-Score for 90-Day Retention Lift
  ROUND((rebook_treat - rebook_ctrl) / SQRT((var_rebook_treat / n_treat) + (var_rebook_ctrl / n_ctrl)), 2) AS retention_z_score
FROM pivoted;
