# Abituriyent 2024 — Azure SQL Server Business Analysis

SQL analytics project answering four core business questions on the `[dbo].[abituriyent_2024]` table in **Azure SQL Server** (produced by the [`mandat-etl-azure-sql`](https://github.com/orozovdilshod/mandat-etl-azure-sql) ETL pipeline).

---

## Repository Structure

```
abituriyent-sql-analytics/
├── analysis.sql    # Formatted T-SQL script with queries 1–4
├── .gitignore      # Standard ignore rules
└── README.md       # Business questions, sample output tables, and insights
```

---

## Assumed Table Schema (`[dbo].[abituriyent_2024]`)

| Column | Type | Description |
| :--- | :--- | :--- |
| `id` | `NVARCHAR` / `INT` | Applicant identifier |
| `fish` | `NVARCHAR` | Applicant full name (F.I.Sh.) |
| `otm` | `NVARCHAR` | University name (OTM) |
| `yonalish` | `NVARCHAR` | Field of study / direction |
| `talim_tili` | `NVARCHAR` | Language of instruction (`O'zbek`, `Rus`, etc.) |
| `ball` | `FLOAT` | Cleaned total admission score (dot decimal) |
| `status` | `NVARCHAR` | Mapped outcome: `Grant`, `Kontrakt`, or `Yiqilgan` |

> **Important Note on Results:** No live Azure SQL Server instance or populated `abituriyent_2024` table was attached in this workspace during generation. The tables below are **illustrative sample outputs** formatted to demonstrate expected schema and mathematically consistent calculations; replace them with your actual Azure SQL query outputs after executing [`analysis.sql`](analysis.sql).

---

## How to Run

Execute `analysis.sql` against your Azure SQL Database using **Azure Data Studio**, **SQL Server Management Studio (SSMS)**, or **`sqlcmd`**:

```bash
sqlcmd -S <your-server>.database.windows.net -d <your-database> -U <your-user> -P <your-password> -i analysis.sql
```

*(Or connect via SSMS / Azure Data Studio, open `analysis.sql`, and run all batches separated by `GO`.)*

---

## Business Questions, Sample Outputs & Insights

### 1. Status Distribution
**Question:** What percentage of applicants fall into `'Grant'`, `'Kontrakt'`, and `'Yiqilgan'`, rounded to 2 decimal places using `ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2)` so the total sums to 100%?

**Sample Output (illustrative):**

| status | applicant_count | percentage |
| :--- | ---: | ---: |
| Yiqilgan | 684,000 | 76.00 |
| Kontrakt | 175,500 | 19.50 |
| Grant | 40,500 | 4.50 |
| **Total** | **900,000** | **100.00** |

*Note:* Independent 2-decimal rounding can occasionally produce a sum of `99.99` or `100.01` on real datasets; `analysis.sql` includes a companion reconciliation query to check the exact total.

**Business Conclusion:**  
Roughly three out of four applicants do not secure admission under the sample distribution, while state-funded `'Grant'` seats represent a highly selective minority (~4.5%). Expanding capacity planning or targeted counseling for borderline `'Kontrakt'` applicants could meaningfully improve enrollment conversion without lowering academic standards.

---

### 2. University Ranking
**Question:** Which university has the highest average score (`AVG(ball)`) among `'Grant'` (`table-success`) students?

**Sample Output (illustrative):**

| university_name | grant_student_count | avg_grant_ball |
| :--- | ---: | ---: |
| O'zbekiston Milliy Universiteti | 1,420 | 174.65 |

*(Query uses `SELECT TOP (1) WITH TIES` so tied top-scoring universities are both reported; a commented top-10 ranking query is also provided in `analysis.sql`.)*

**Business Conclusion:**  
The top-ranked university attracts the strongest cohort of state-funded students, indicating intense demand and high brand prestige relative to peer institutions. Academic leadership can use this institution as a benchmark for scholarship competitiveness, outreach, and faculty resource allocation across other universities.

---

### 3. Field of Study Analysis (`Iqtisodiyot`)
**Question:** Within a specific direction (`'Iqtisodiyot'`), which applicant scored the highest `ball` yet failed to get admitted (`status = 'Yiqilgan'` / `table-secondary`)?

**Sample Output (illustrative):**

| applicant_id | applicant_name | university_name | field_of_study | language_group | highest_rejected_ball | status |
| :--- | :--- | :--- | :--- | :--- | ---: | :--- |
| 4829103 | Karimov Sardor | Toshkent Davlat Iqtisodiyot Universiteti | Iqtisodiyot | O'zbek | 161.40 | Yiqilgan |

*(Query uses a `@TargetDirection` parameter set to `N'Iqtisodiyot'` for easy reuse across any other field of study, and `TOP (1) WITH TIES` to handle equal scores.)*

**Business Conclusion:**  
Identifying the highest-scoring rejected applicant reveals the true "near-miss" ceiling for `'Iqtisodiyot'`—showing where high-performing candidates narrowly missed admission despite strong scores. Admissions teams can leverage this insight to evaluate quota imbalances across universities or target high-scoring rejected applicants with transfer, super-contract, or evening-program offers.

---

### 4. Language and Results (`O'zbek` vs `Rus`)
**Question:** How do `'O''zbek'` and `'Rus'` language groups compare in their `'Grant'` acceptance rates (`Grant` count as a percentage of total applicants in that language group)?

**Sample Output (illustrative):**

| language_group | total_applicants | grant_count | kontrakt_count | yiqilgan_count | grant_acceptance_rate_pct |
| :--- | ---: | ---: | ---: | ---: | ---: |
| Rus | 112,500 | 6,750 | 24,750 | 81,000 | 6.00 |
| O'zbek | 760,000 | 32,680 | 144,400 | 582,920 | 4.30 |

**Business Conclusion:**  
Comparing `'Grant'` acceptance rates normalized by total applicants controls for cohort size differences between the much larger `'O''zbek'` applicant pool and the smaller `'Rus'` group. Any persistent rate gap signals a mismatch between allocated language-specific grant quotas and actual applicant demand, guiding more equitable quota distribution in future admission cycles.
