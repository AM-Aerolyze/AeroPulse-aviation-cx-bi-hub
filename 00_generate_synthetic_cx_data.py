import csv
import random
from datetime import datetime, timedelta

random.seed(42)
print("Generating 275,000+ synthetic aviation CX records...")

n_flights = 25000
routes = [
    ('DOH', 'LHR', 'Europe', 7.0, 'A350-1000'),
    ('DOH', 'JFK', 'Americas', 14.0, 'B777-300ER'),
    ('DOH', 'SIN', 'Asia-Pacific', 7.5, 'A350-900'),
    ('DOH', 'SYD', 'Asia-Pacific', 14.5, 'A380-800'),
    ('DOH', 'CDG', 'Europe', 6.8, 'B787-9'),
    ('DOH', 'DXB', 'Middle East', 1.2, 'A320'),
    ('DOH', 'NRT', 'Asia-Pacific', 11.5, 'B777-300ER'),
    ('DOH', 'FRA', 'Europe', 6.5, 'B787-9'),
    ('DOH', 'MLE', 'South Asia', 4.8, 'B777-300ER'),
    ('DOH', 'CAI', 'Middle East', 3.5, 'A330-300')
]
causes = ['ATC Congestion', 'Weather', 'Technical Maintenance', 'Late Inbound Aircraft', 'Crew Connection']
cause_weights = [0.30, 0.20, 0.15, 0.25, 0.10]
start_date = datetime(2026, 1, 1)

flights = []
with open('raw_flight_operations.csv', 'w', newline='', encoding='utf-8') as f:
    writer = csv.writer(f)
    writer.writerow([
        'flight_id', 'flight_date', 'origin', 'destination', 'region',
        'aircraft_type', 'flight_duration_hrs', 'departure_delay_mins',
        'delay_cause', 'is_irrops'
    ])
    for i in range(n_flights):
        fid = f'QR{10000 + i}'
        fdate = (start_date + timedelta(days=random.randint(0, 330))).strftime('%Y-%m-%d')
        orig, dest, reg, dur, ac = random.choice(routes)
        if random.random() < 0.22:
            dmins = int(random.expovariate(1 / 55.0) + 15)
            dcause = random.choices(causes, weights=cause_weights, k=1)[0]
        else:
            dmins = random.randint(0, 13)
            dcause = 'On-Time'
        irrops = 1 if dmins >= 60 else 0
        flights.append((fid, dmins, irrops))
        writer.writerow([fid, fdate, orig, dest, reg, ac, dur, dmins, dcause, irrops])

n_pax = 250000
cabins = ['Economy', 'Business', 'First']
cabin_w = [0.76, 0.19, 0.05]
tiers = ['Burgundy', 'Silver', 'Gold', 'Platinum']
tier_w = [0.50, 0.25, 0.15, 0.10]
purposes = ['Business', 'Leisure', 'Transit Hub']
purpose_w = [0.35, 0.40, 0.25]

def clamp_score(val):
    return max(1, min(5, int(round(val))))

ab_count = 0
with open('raw_passenger_surveys.csv', 'w', newline='', encoding='utf-8') as f_pax, \
     open('raw_irrops_ab_experiment.csv', 'w', newline='', encoding='utf-8') as f_ab:

    pax_writer = csv.writer(f_pax)
    pax_writer.writerow([
        'journey_id', 'flight_id', 'passenger_id', 'cabin_class', 'loyalty_tier',
        'travel_purpose', 'csat_digital_app', 'csat_checkin_lounge',
        'csat_boarding', 'csat_inflight_service', 'csat_baggage_arrival', 'nps_score'
    ])

    ab_writer = csv.writer(f_ab)
    ab_writer.writerow([
        'experiment_id', 'journey_id', 'flight_id', 'experiment_group',
        'post_recovery_nps', 'repeat_booking_90d'
    ])

    for i in range(n_pax):
        jid = f'JRN-{1000000 + i}'
        fid, dmins, irrops = random.choice(flights)
        pid = f'PAX-{random.randint(100000, 999999)}'
        cabin = random.choices(cabins, weights=cabin_w, k=1)[0]
        tier = random.choices(tiers, weights=tier_w, k=1)[0]
        purpose = random.choices(purposes, weights=purpose_w, k=1)[0]

        boost = 0.45 if cabin in ('Business', 'First') else 0.0
        penalty = -1.45 if dmins >= 60 else (-0.50 if dmins >= 20 else 0.0)
        adj = boost + penalty

        s_dig = clamp_score(random.gauss(4.2 + adj, 0.7))
        s_chk = clamp_score(random.gauss(4.1 + adj, 0.7))
        s_brd = clamp_score(random.gauss(4.0 + adj, 0.7))
        s_inf = clamp_score(random.gauss(4.4 + adj, 0.7))
        s_bag = clamp_score(random.gauss(3.9 + adj, 0.7))

        avg_s = (s_dig + s_chk + s_brd + s_inf + s_bag) / 5.0
        nps = max(0, min(10, int(round((avg_s * 2) + random.gauss(0, 0.8)))))

        pax_writer.writerow([jid, fid, pid, cabin, tier, purpose, s_dig, s_chk, s_brd, s_inf, s_bag, nps])

        if irrops == 1:
            ab_count += 1
            grp = 'Treatment_Proactive_Recovery' if random.random() < 0.5 else 'Control_Standard'
            if grp == 'Treatment_Proactive_Recovery':
                lift = 2 if random.random() < 0.6 else 3
                rec_nps = min(10, nps + lift)
                rebook = 1 if random.random() < 0.74 else 0
            else:
                rec_nps = nps
                rebook = 1 if random.random() < 0.48 else 0
            ab_writer.writerow(['EXP-IRROPS-2026-Q3', jid, fid, grp, rec_nps, rebook])

print("Done! Generated:")
print(f"- raw_flight_operations.csv: {n_flights:,} rows")
print(f"- raw_passenger_surveys.csv: {n_pax:,} rows")
print(f"- raw_irrops_ab_experiment.csv: {ab_count:,} rows")
