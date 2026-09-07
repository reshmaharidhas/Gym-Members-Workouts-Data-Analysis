SELECT * FROM gym_members_exercise_tracking;

CREATE TABLE gym_members_exercise_tracking_cleaned AS SELECT * FROM gym_members_exercise_tracking;

SELECT * FROM gym_members_exercise_tracking_cleaned;

-- Count of rows
SELECT COUNT(*) FROM gym_members_exercise_tracking_cleaned; -- 973 rows
-- Datatype of columns
SHOW COLUMNS FROM gym_members_exercise_tracking_cleaned;
-- Null values
SELECT * FROM gym_members_exercise_tracking_cleaned 
WHERE 
Age IS NULL OR 
Gender IS NULL OR 
`Weight (kg)` IS NULL OR 
`Height (m)` IS NULL OR 
Max_BPM IS NULL OR 
Avg_BPM IS NULL OR 
Resting_BPM IS NULL OR 
`Session_Duration (hours)` IS NULL OR 
Calories_Burned IS NULL OR 
Workout_Type IS NULL OR 
Fat_Percentage IS NULL OR 
`Water_Intake (liters)` IS NULL OR 
`Workout_Frequency (days/week)` IS NULL OR 
Experience_Level IS NULL OR 
BMI IS NULL;  -- No NULL values

-- Finding duplicate rows
WITH DuplicateRowsCTE AS (
	SELECT Age,Gender,`Weight (kg)`,`Height (m)`,Workout_Type,BMI,
    DENSE_RANK() OVER(PARTITION BY Age,Gender,`Weight (kg)`,Workout_Type,BMI ORDER BY Fat_Percentage) AS denseRank FROM gym_members_exercise_tracking_cleaned
)
SELECT * FROM DuplicateRowsCTE WHERE denseRank>1;  -- No duplicates
-- Checking inconsistencies in data
SELECT DISTINCT(Gender) FROM gym_members_exercise_tracking_cleaned;
SELECT Gender,COUNT(Gender) FROM gym_members_exercise_tracking_cleaned GROUP BY Gender;  -- 511 Male, 462 Female
SELECT Workout_Type,COUNT(Workout_Type) FROM gym_members_exercise_tracking_cleaned GROUP BY Workout_Type;  -- Yoga, HIIT, Cardio, Strength
SELECT Age,COUNT(Age) FROM gym_members_exercise_tracking_cleaned GROUP BY Age ORDER BY Age;  -- 18 to 59 age
-- Exploring minimum values
SELECT MIN(`Weight (kg)`),
MIN(`Height (m)`),MIN(Max_BPM),
MIN(Avg_BPM),MIN(Resting_BPM),
MIN(`Session_Duration (hours)`),
MIN(Calories_Burned),MIN(`Water_Intake (liters)`),MIN(`Workout_Frequency (days/week)`),
MIN(Experience_Level),MIN(BMI) 
FROM gym_members_exercise_tracking_cleaned;
-- Exploring maximum values
SELECT MAX(`Weight (kg)`),
MAX(`Height (m)`),
MAX(Max_BPM),
MAX(Avg_BPM),
MAX(Resting_BPM),
MAX(`Session_Duration (hours)`),
MAX(Calories_Burned),
MAX(`Water_Intake (liters)`),
MAX(`Workout_Frequency (days/week)`),
MAX(Experience_Level),
MAX(BMI) 
FROM gym_members_exercise_tracking_cleaned;

/* DATA CLEANING */
-- Renaming column names in dataset.
ALTER TABLE gym_members_exercise_tracking_cleaned 
RENAME COLUMN `Weight (kg)` to weight_kg,
RENAME COLUMN Age TO age,
RENAME COLUMN Gender TO gender,
RENAME COLUMN `Height (m)` TO height_m,
RENAME COLUMN Max_BPM TO max_bpm,
RENAME COLUMN Avg_BPM TO average_bpm,
RENAME COLUMN Resting_BPM TO resting_bpm,
RENAME COLUMN `Session_Duration (hours)` TO session_duration_in_hour,
RENAME COLUMN Calories_Burned TO calories_burned,
RENAME COLUMN Workout_Type TO workout_type,
RENAME COLUMN Fat_Percentage TO fat_percentage,
RENAME COLUMN `Water_Intake (liters)` TO water_intake_in_litre,
RENAME COLUMN `Workout_Frequency (days/week)` TO workout_frequency_days_per_week,
RENAME COLUMN Experience_Level TO experience_level,
RENAME COLUMN BMI TO bmi;
-- Trimming extra spaces around text data in columns.
UPDATE gym_members_exercise_tracking_cleaned SET gender=TRIM(gender);
UPDATE gym_members_exercise_tracking_cleaned SET workout_type=TRIM(workout_type);
-- Checking if BMI is correctly calculated from weight and height.
SELECT age,gender,weight_kg,height_m,
bmi,ROUND((weight_kg/(height_m*height_m)),2) AS calculated_bmi
FROM gym_members_exercise_tracking_cleaned 
WHERE 
bmi<>ROUND((weight_kg/(height_m*height_m)),2);  -- 3 rows have 0.1 difference in calculated bmi from stored bmi. Hence no update.
-- Feature Engineering
-- Create new column for BMI Categories
ALTER TABLE gym_members_exercise_tracking_cleaned ADD COLUMN bmi_category VARCHAR(255);
UPDATE gym_members_exercise_tracking_cleaned SET bmi_category=
CASE 
WHEN bmi<18.5 THEN 'Underweight' 
WHEN bmi BETWEEN 18.5 AND 24.9 THEN 'Healthy weight'
WHEN bmi BETWEEN 25 AND 29.9 THEN 'Overweight'
WHEN bmi BETWEEN 30 AND 39.9 THEN 'Obesity'
ELSE 'Severely Obese' 
END;
-- Create new column for categorizing age group.
ALTER TABLE gym_members_exercise_tracking_cleaned ADD COLUMN age_group VARCHAR(255);
UPDATE gym_members_exercise_tracking_cleaned 
SET 
age_group=CASE 
WHEN age<=19 THEN 'Teenager' 
WHEN age>19 AND age<25 THEN 'Youth' 
WHEN age>=25 AND age<45 THEN 'Young Adult' 
ELSE 'Middle aged' 
END;
-- Create new column experience tier for exercising.
ALTER TABLE gym_members_exercise_tracking_cleaned ADD COLUMN experience_tier VARCHAR(255);
UPDATE gym_members_exercise_tracking_cleaned 
SET experience_tier=CASE 
WHEN experience_level=1 THEN 'Beginner' 
WHEN experience_level=2 THEN 'Intermediate' 
ELSE 'Advanced' 
END;
-- Heart Rate Reserver (HRR) column
ALTER TABLE gym_members_exercise_tracking_cleaned ADD COLUMN heart_rate_reserve INT;
UPDATE gym_members_exercise_tracking_cleaned SET heart_rate_reserve=max_bpm-resting_bpm;
-- Intensity percentage
ALTER TABLE gym_members_exercise_tracking_cleaned ADD COLUMN intensity_pct FLOAT;
UPDATE gym_members_exercise_tracking_cleaned SET intensity_pct=((average_bpm-resting_bpm)/heart_rate_reserve*100);
-- HR zone
ALTER TABLE gym_members_exercise_tracking_cleaned ADD COLUMN heart_rate_zone VARCHAR(255);
UPDATE gym_members_exercise_tracking_cleaned 
SET heart_rate_zone=CASE 
WHEN intensity_pct<30 THEN 'Very Light' 
WHEN intensity_pct>=30 AND intensity_pct<40 THEN 'Light' 
WHEN intensity_pct>=40 AND intensity_pct<60 THEN 'Moderate' 
WHEN intensity_pct>=60 AND intensity_pct<85 THEN 'Vigorous' 
ELSE 'Very hard' 
END;
-- Change positions of columns.
ALTER TABLE gym_members_exercise_tracking_cleaned MODIFY COLUMN age_group VARCHAR(255) AFTER age;
ALTER TABLE gym_members_exercise_tracking_cleaned MODIFY COLUMN experience_tier VARCHAR(255) AFTER experience_level;
ALTER TABLE gym_members_exercise_tracking_cleaned MODIFY COLUMN heart_rate_reserve INT AFTER resting_bpm;
ALTER TABLE gym_members_exercise_tracking_cleaned MODIFY COLUMN intensity_pct FLOAT AFTER heart_rate_reserve;
ALTER TABLE gym_members_exercise_tracking_cleaned MODIFY COLUMN heart_rate_zone VARCHAR(255) AFTER intensity_pct;

SELECT heart_rate_zone,COUNT(*) FROM gym_members_exercise_tracking_cleaned GROUP BY heart_rate_zone;
SELECT * FROM gym_members_exercise_tracking_cleaned WHERE heart_rate_zone LIKE 'Light';
-- Check if the max_bpm column is pre-calculated maximum BPM or maximum BPM during workout session.
SELECT * FROM gym_members_exercise_tracking_cleaned WHERE AGE=29 AND gender LIKE 'Male';
-- It is workout session max BPM. Hence let us rename that column to session_max_bpm.
ALTER TABLE gym_members_exercise_tracking_cleaned RENAME COLUMN max_bpm TO session_max_bpm;
-- Rename column name 'average_bpm' to 'session_avg_bpm'.
ALTER TABLE gym_members_exercise_tracking_cleaned RENAME COLUMN average_bpm TO session_avg_bpm;

/* Data Validation after Data cleaning */
SHOW COLUMNS FROM gym_members_exercise_tracking_cleaned;
SELECT * FROM gym_members_exercise_tracking_cleaned;
SELECT COUNT(*) FROM gym_members_exercise_tracking_cleaned; -- 973 rows


SELECT * FROM gym_members_exercise_tracking_cleaned;