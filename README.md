# AeroPulse | Aviation Customer Experience (CX) & IRROPS Recovery Data Product

**[Launch Live Interactive Executive Dashboard (GitHub Pages)](https://am-aerolyze.github.io/AeroPulse-aviation-cx-bi-hub/)**

An end-to-end **Enterprise Business Intelligence & Statistical Experimentation Data Product** modeled on global hub-and-spoke aviation operations (Doha Hub — DOH). Built on **Google Cloud BigQuery**, **Python**, **Statistical SQL**, and **Microsoft Power BI**, this solution transforms **299,862 passenger and flight records** into self-service executive decision intelligence.

---

## Executive Summary & Business Impact

* **Hub-Wide CX Baseline (`250,000` Journeys / `25,000` Flights):** Established end-to-end customer journey tracking across global DOH routes, four privilege tiers (`Burgundy`, `Silver`, `Gold`, `Platinum`), and three cabin classes (`Economy`, `Business`, `First`), capturing an overall **Net Promoter Score (NPS) of `+24.70`**, **Composite CSAT of `4.00 / 5.00`**, and an **IRROPS Disruption Rate of `9.9%`**.
* **Quantified Cost of Unmitigated Disruptions:** Severe flight disruptions (`60m+` delays / IRROPS) cause NPS to plummet from **`+41` / `+42`** (On-Time `<15m`) down to **`-75` to `-83`** across major intercontinental routes (`DOH-JFK`, `DOH-LHR`, `DOH-SYD`).
* **Proactive IRROPS Recovery A/B Experiment (`24,862` Disrupted Passengers):** Randomized controlled experiment evaluating automated digital rebooking, lounge access, and meal vouchers (*Treatment*) against standard reactive support (*Control*):
  * **Post-Recovery NPS Rating Lift:** **`+2.36` points** (`0–10` scale), validated at **Z = 150.07 (p < 0.0001)**.
  * **90-Day Repeat Booking Retention Lift:** **`+25.06` to `+26.31` percentage points** (`~49%` Control vs. `~75%` Treatment) across every delay root cause (*Weather, Technical Maintenance, Crew Connection, Late Inbound Aircraft, ATC Congestion*).

> **Analysis:** See [`Executive_CX_Briefing_Note.md`](Executive_CX_Briefing_Note.md) for the complete boardroom diagnostic and recommended operational actions.

---

## System Architecture & Data Pipeline

```text
[Synthetic Aviation Engine (Python)] ──► 299,862 Records (Flights, Surveys, A/B Logs)
               │
               ▼
[GCP BigQuery: cx_raw_zone]         ──► Raw Ingestion Layer
               │
               ▼
[GCP BigQuery: cx_data_mart]        ──► Partitioned & Clustered Star Schema
  ├── dim_flight_operations         ──► 25,000 Flight Legs (Clustered by route_pair, operational_status)
  ├── fact_passenger_journey        ──► 250,000 Journeys (Partitioned by flight_date, Weighted Composite CSAT)
  └── vw_irrops_ab_experiment_results ► Pre-aggregated Statistical Experiment View
               │
               ▼
[Microsoft Power BI & Web App]      ──► Semantic DAX Layer + 2-Page C-Suite Interactive Dashboard
```

---

## Dashboard Showcase

### 1. Executive CX Overview (`Page 1`)
Monitors macro fleet satisfaction, route-level NPS divergence by operational status, and touchpoint CSAT across cabin classes with real-time `Region` and `Loyalty Tier` cross-filtering.

![Executive CX Overview](01_executive_cx_overview.png)

### 2. IRROPS Proactive Recovery A/B Experiment Lab (`Page 2`)
Isolates disrupted journeys (`25K` sample) to measure statistically significant gains in post-recovery NPS (`+2.36`) and 90-day customer retention (`+25.06%`) segmented by cabin class and root delay cause.

![IRROPS A/B Recovery Lab](02_irrops_ab_recovery_lab.png)

---

## Repository Structure

```text
aeropulse-aviation-cx-bi-hub/
├── assets/
│   ├── 01_executive_cx_overview.png
│   └── 02_irrops_ab_recovery_lab.png
├── 00_generate_synthetic_cx_data.py
├── 01_bigquery_cx_star_schema.sql
├── 02_cx_ab_experiment_validation.sql
├── AeroPulse_CX_Data_Product.pbix
├── Executive_CX_Briefing_Note.md
├── index.html
└── README.md
```

---

## Semantic DAX Layer Highlights

```dax
IRROPS Disruption Rate % = 
DIVIDE(
    CALCULATE(COUNT(fact_passenger_journey[journey_id]), fact_passenger_journey[is_irrops] = 1),
    COUNT(fact_passenger_journey[journey_id]),
    0
)

IRROPS 90d Retention Lift = 
VAR TreatRate = CALCULATE(AVERAGE(vw_irrops_ab_experiment_results[repeat_booking_rate_pct]), vw_irrops_ab_experiment_results[experiment_group] = "Treatment_Proactive_Recovery") / 100
VAR CtrlRate = CALCULATE(AVERAGE(vw_irrops_ab_experiment_results[repeat_booking_rate_pct]), vw_irrops_ab_experiment_results[experiment_group] = "Control_Standard") / 100
RETURN TreatRate - CtrlRate
```

Disclaimer

AeroPulse is a fictional aviation brand created strictly for data analytics and business intelligence portfolio demonstration. All flight operations, customer experience scores, loyalty tiers, and A/B experiment datasets in this repository are synthetically generated and do not represent proprietary data, operational metrics, or official affiliations with any real-world airline.
