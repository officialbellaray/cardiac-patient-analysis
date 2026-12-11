"""Cardiac patient dataset analysis (Python / pandas).

Author: Bella Glory Ugochukwu
Data:   data/medical_dataset_clean.csv  (1,319 patient records, 9 variables)
Run:    python python/medical_analysis.py
Note:   descriptive analysis only. This is not a diagnostic or clinical tool.
"""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "outputs"
OUT.mkdir(exist_ok=True)

df = pd.read_csv(ROOT / "data/medical_dataset_clean.csv")
df.columns = ["age", "gender", "heart_rate", "systolic", "diastolic", "blood_sugar", "ck_mb", "troponin", "result"]

# ---------------------------------------------------------- 1. QUALITY
print("DATA QUALITY")
print("  rows:", len(df), "| missing:", int(df.isna().sum().sum()), "| duplicates:", int(df.duplicated().sum()))

implausible = (~df["heart_rate"].between(20, 250)) | (~df["systolic"].between(50, 300)) | \
              (~df["diastolic"].between(20, 200))
print(f"  implausible vital signs: {int(implausible.sum())} rows "
      f"(heart rate values: {sorted(int(x) for x in df.loc[~df["heart_rate"].between(20, 250), "heart_rate"].unique())}, "
      f"systolic below 50: {int((df['systolic'] < 50).sum())})")
print("  -> flagged and excluded from blood-pressure and heart-rate averages only\n")
clean = df.loc[~implausible]

df["positive"] = (df["result"] == "positive").astype(int)
clean = clean.assign(positive=(clean["result"] == "positive").astype(int))

# ------------------------------------------------------------ 2. OVERVIEW
n_pos = int(df["positive"].sum())
print(f"OUTCOME: {n_pos} of {len(df)} patients positive ({100 * n_pos / len(df):.1f}%)")
print("  (This is a high share: the dataset is not a random sample of the general population.)\n")

# ------------------------------------------------------- 3. RATE BY GROUP
by_gender = df.groupby("gender")["positive"].agg(patients="count", positives="sum", rate="mean")
by_gender["rate"] = (100 * by_gender["rate"]).round(1)
print("POSITIVE RATE BY GENDER\n", by_gender, "\n")

bands = pd.cut(df["age"], [0, 39, 49, 59, 69, 120], labels=["<40", "40-49", "50-59", "60-69", "70+"])
by_age = df.groupby(bands, observed=True)["positive"].agg(patients="count", rate="mean")
by_age["rate"] = (100 * by_age["rate"]).round(1)
print("POSITIVE RATE BY AGE BAND\n", by_age, "\n")

# ---------------------------------------------- 4. MEASUREMENTS BY RESULT
avg = clean.groupby("result")[["age", "heart_rate", "systolic", "diastolic", "blood_sugar", "ck_mb", "troponin"]].mean()
print("AVERAGES BY RESULT (implausible vitals excluded)\n", avg.round(3).T, "\n")
ratio_tn = avg.loc["positive", "troponin"] / avg.loc["negative", "troponin"]
ratio_ck = avg.loc["positive", "ck_mb"] / avg.loc["negative", "ck_mb"]
print(f"  Troponin is {ratio_tn:.0f}x higher and CK-MB {ratio_ck:.0f}x higher in positive cases.\n")

# ---------------------------------------- 5. SIMPLE MARKER RULE (screening view)
flag = (df["troponin"] > 0.014) | (df["ck_mb"] > 5)
tp, fn = int((flag & (df["positive"] == 1)).sum()), int((~flag & (df["positive"] == 1)).sum())
fp, tn = int((flag & (df["positive"] == 0)).sum()), int((~flag & (df["positive"] == 0)).sum())
print("MARKER RULE: flag if troponin > 0.014 or CK-MB > 5")
print(f"  caught {tp} of {tp + fn} positives ({100 * tp / (tp + fn):.1f}%), "
      f"correctly cleared {tn} of {tn + fp} negatives ({100 * tn / (tn + fp):.1f}%)\n")

# ------------------------------------------------------------- 6. CHARTS
plt.style.use("seaborn-v0_8-whitegrid")
fig, ax = plt.subplots(1, 3, figsize=(15, 4.5))

by_age["rate"].plot.bar(ax=ax[0], color="#2E5E9E", rot=0)
ax[0].set_title("Positive rate (%) by age band")
ax[0].set_ylim(0, 100)

by_gender["rate"].plot.bar(ax=ax[1], color="#2E5E9E", rot=0)
ax[1].set_title("Positive rate (%) by gender")
ax[1].set_ylim(0, 100)

clean.boxplot(column="troponin", by="result", ax=ax[2])
ax[2].set_yscale("log")
ax[2].set_title("Troponin by result (log scale)")
ax[2].set_xlabel("")
fig.suptitle("")
fig.tight_layout()
fig.savefig(OUT / "medical_overview.png", dpi=150)

avg.round(3).to_csv(OUT / "medical_averages_by_result.csv")
print("Saved charts and tables to", OUT)
