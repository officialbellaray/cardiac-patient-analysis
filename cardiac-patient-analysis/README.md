# Cardiac Patient Dataset Analysis

Exploratory analysis of 1,319 patient records (9 variables: age, gender, heart rate, blood pressure, blood sugar, CK-MB, troponin, result), done in **SQL**, **Python (pandas)** and **Excel (Pivot Tables)**. Every figure below was produced in both SQL and Python and matches.

> Descriptive analysis only. This is not a diagnostic or clinical tool.

## Project structure

| Folder | Contents |
|---|---|
| `data/` | Cleaned dataset (CSV) |
| `excel/` | Excel workbook with 11 Pivot Tables and 11 charts |
| `sql/` | `medical_analysis.sql`: data checks, rates by group, marker rule, quartiles |
| `python/` | `medical_analysis.py`: the same analysis in pandas, plus charts |
| `outputs/` | Charts and summary table produced by the Python script |

## How to run

```bash
pip install pandas matplotlib
python run_sql.py                      # runs the SQL file on the CSV (SQLite)
python python/medical_analysis.py      # prints findings, saves charts to outputs/
```

## Key findings

- **Data quality:** 0 missing values and 0 duplicates, but **4 implausible vital signs remained** in the "cleaned" file: three heart rates of 1,111 bpm and one systolic pressure of 42. They are flagged and excluded from the heart-rate and blood-pressure averages.
- **61.4% of patients (810 of 1,319) are positive.**
- **Age:** the positive rate rises from 38.8% under 40 to 77.1% at 70 and over.
- **Gender:** 64.7% in men versus 55.0% in women.
- **Markers:** average troponin is about 22x higher and CK-MB about 9x higher in positive cases (23.3 vs 2.6 for CK-MB).
- **Simple marker rule** (troponin > 0.014 or CK-MB > 5): flags 805 of 810 positives (99.4%) and clears 478 of 509 negatives (93.9%).

![Overview](outputs/medical_overview.png)

## Limits

- The positive rate is far above any general population, so the sample is **not representative**.
- The result label is probably defined partly from these cardiac markers, so the marker rule's accuracy is partly circular.
- Descriptive findings only; no causal or clinical claims.

## Tools
Python (pandas, matplotlib), SQL (SQLite: CTEs, window functions, CASE), Excel (Pivot Tables, charts).

*Author: Bella Glory Ugochukwu*
