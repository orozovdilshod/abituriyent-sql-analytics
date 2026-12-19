---------------------------------------------------------------------
-- Project  : Abituriyent 2024 - Azure SQL Server Business Analysis
-- Database : Azure SQL Server
-- Table    : [dbo].[abituriyent_2024]
-- File     : analysis.sql
--
-- Assumed column names (from mandat_uzbmb_uz_2025 ETL output):
--   [id]          - Applicant ID
--   [fish]        - Applicant full name (F.I.Sh.)
--   [otm]         - University name (OTM)
--   [yonalish]    - Field of study / direction
--   [talim_tili]  - Language of instruction (e.g., 'O''zbek', 'Rus')
--   [ball]        - Cleaned admission score (FLOAT)
--   [status]      - Mapped status: 'Grant', 'Kontrakt', 'Yiqilgan'
--   [TR class]    - Original row class ('table-success', 'table-warning', 'table-secondary', ...)
---------------------------------------------------------------------

-- 1
-- Status Distribution:
-- Percentage of applicants for 'Grant', 'Kontrakt', and 'Yiqilgan'.
-- Uses the window sum formula ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2).

SELECT
    a.status,
    COUNT(*) AS applicant_count,
    CAST(
        ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2)
        AS DECIMAL(5, 2)
    ) AS percentage
FROM [dbo].[abituriyent_2024] AS a
WHERE a.status IN (N'Grant', N'Kontrakt', N'Yiqilgan')
GROUP BY a.status
ORDER BY applicant_count DESC;
GO

-- Optional reconciliation check to confirm total counts and summed percentages
SELECT
    SUM(s.applicant_count) AS total_applicants,
    SUM(s.percentage) AS total_percentage
FROM (
    SELECT
        a.status,
        COUNT(*) AS applicant_count,
        CAST(
            ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER(), 2)
            AS DECIMAL(5, 2)
        ) AS percentage
    FROM [dbo].[abituriyent_2024] AS a
    WHERE a.status IN (N'Grant', N'Kontrakt', N'Yiqilgan')
    GROUP BY a.status
) AS s;
GO


-- 2
-- University Ranking:
-- Find the top university with the highest average score (AVG(ball))
-- among 'Grant' (TR class = 'table-success') students.

SELECT TOP (1) WITH TIES
    a.otm AS university_name,
    COUNT(*) AS grant_student_count,
    CAST(ROUND(AVG(CAST(a.ball AS FLOAT)), 2) AS DECIMAL(6, 2)) AS avg_grant_ball
FROM [dbo].[abituriyent_2024] AS a
WHERE a.status = N'Grant'
  AND a.ball IS NOT NULL
  AND a.otm IS NOT NULL
GROUP BY a.otm
ORDER BY avg_grant_ball DESC;
GO

-- Optional full ranking (top 10 universities) for executive context
/*
SELECT TOP (10)
    DENSE_RANK() OVER (ORDER BY AVG(CAST(a.ball AS FLOAT)) DESC) AS rank_pos,
    a.otm AS university_name,
    COUNT(*) AS grant_student_count,
    CAST(ROUND(AVG(CAST(a.ball AS FLOAT)), 2) AS DECIMAL(6, 2)) AS avg_grant_ball
FROM [dbo].[abituriyent_2024] AS a
WHERE a.status = N'Grant'
  AND a.ball IS NOT NULL
  AND a.otm IS NOT NULL
GROUP BY a.otm
ORDER BY avg_grant_ball DESC;
GO
*/


-- 3
-- Field of Study Analysis:
-- Select a specific direction ('Iqtisodiyot') and find the applicant(s)
-- who scored the highest ball but failed to get admitted (status = 'Yiqilgan').

DECLARE @TargetDirection NVARCHAR(200) = N'Iqtisodiyot';

SELECT TOP (1) WITH TIES
    a.id AS applicant_id,
    a.fish AS applicant_name,
    a.otm AS university_name,
    a.yonalish AS field_of_study,
    a.talim_tili AS language_group,
    a.ball AS highest_rejected_ball,
    a.status
FROM [dbo].[abituriyent_2024] AS a
WHERE a.status = N'Yiqilgan'
  AND a.ball IS NOT NULL
  AND a.yonalish LIKE N'%' + @TargetDirection + N'%'
ORDER BY a.ball DESC;
GO


-- 4
-- Language and Results:
-- Compare 'O''zbek' and 'Rus' language groups' grant acceptance rates
-- (Grant percentage out of total applicants in that language group).

SELECT
    a.talim_tili AS language_group,
    COUNT(*) AS total_applicants,
    SUM(CASE WHEN a.status = N'Grant' THEN 1 ELSE 0 END) AS grant_count,
    SUM(CASE WHEN a.status = N'Kontrakt' THEN 1 ELSE 0 END) AS kontrakt_count,
    SUM(CASE WHEN a.status = N'Yiqilgan' THEN 1 ELSE 0 END) AS yiqilgan_count,
    CAST(
        ROUND(
            100.0 * SUM(CASE WHEN a.status = N'Grant' THEN 1 ELSE 0 END)
            / NULLIF(COUNT(*), 0),
            2
        ) AS DECIMAL(5, 2)
    ) AS grant_acceptance_rate_pct
FROM [dbo].[abituriyent_2024] AS a
WHERE a.talim_tili IN (N'O''zbek', N'Rus')
GROUP BY a.talim_tili
ORDER BY grant_acceptance_rate_pct DESC;
GO
