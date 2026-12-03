-- 1.1. Сравнение студентов внутри учебных групп по среднему баллу.

CREATE OR REPLACE VIEW v_student_group_rating AS
WITH student_metrics AS (
    SELECT
        s.id AS student_id,
        s.first_name,
        s.last_name,
        s.group_id,
        COALESCE(g.name, 'Без группы') AS group_name,
        COUNT(r.grade) AS graded_disciplines_count,
        ROUND(AVG(r.grade)::numeric, 2) AS avg_grade
    FROM students AS s
    LEFT JOIN groups AS g
        ON g.id = s.group_id
    LEFT JOIN register AS r
        ON r.student_id = s.id
       AND r.status = 'Завершено'
       AND r.grade IS NOT NULL
    GROUP BY
        s.id,
        s.first_name,
        s.last_name,
        s.group_id,
        g.name
)
SELECT
    student_id,
    first_name,
    last_name,
    group_id,
    group_name,
    graded_disciplines_count,
    avg_grade,
    RANK() OVER (
        PARTITION BY group_id
        ORDER BY avg_grade DESC NULLS LAST
    ) AS place_in_group
FROM student_metrics;

SELECT
    student_id,
    last_name,
    first_name,
    group_name,
    graded_disciplines_count,
    avg_grade,
    place_in_group
FROM v_student_group_rating
ORDER BY group_name, place_in_group, student_id;


-- 1.2. Анализ последовательности регистраций одного студента.

WITH event_sequence AS (
    SELECT
        r.student_id,
        s.last_name,
        s.first_name,
        r.discipline_id,
        d.title AS discipline_title,
        r.register_date,
        r.status,
        r.grade,
        LAG(r.register_date) OVER event_order AS previous_event_date,
        LAG(d.title) OVER event_order AS previous_discipline_title,
        LAG(r.grade) OVER event_order AS previous_grade
    FROM register AS r
    JOIN students AS s
        ON s.id = r.student_id
    JOIN discipline AS d
        ON d.id = r.discipline_id
    WINDOW event_order AS (
        PARTITION BY r.student_id
        ORDER BY r.register_date, r.discipline_id
    )
)
SELECT
    student_id,
    last_name,
    first_name,
    discipline_title,
    register_date,
    status,
    grade AS current_grade,
    previous_discipline_title,
    previous_event_date,
    previous_grade,
    register_date - previous_event_date AS days_since_previous_event,
    grade - previous_grade AS grade_change,
    CASE
        WHEN previous_event_date IS NULL
            THEN 'Первое событие'
        WHEN previous_grade IS NULL OR grade IS NULL
            THEN 'Сравнение невозможно: отсутствует оценка'
        WHEN grade > previous_grade
            THEN 'Оценка выше предыдущей'
        WHEN grade < previous_grade
            THEN 'Оценка ниже предыдущей'
        ELSE 'Оценка не изменилась'
    END AS comparison_result
FROM event_sequence
ORDER BY student_id, register_date, discipline_id;


-- 1.3. Анализ вклада каждой регистрации в сумму баллов студента.

WITH operation_points AS (
    SELECT
        r.student_id,
        s.last_name,
        s.first_name,
        r.discipline_id,
        d.title AS discipline_title,
        r.register_date,
        r.status,
        r.grade,
        CASE
            WHEN r.status = 'Завершено' AND r.grade IS NOT NULL
                THEN r.grade::numeric
            ELSE 0::numeric
        END AS points_in_total
    FROM register AS r
    JOIN students AS s
        ON s.id = r.student_id
    JOIN discipline AS d
        ON d.id = r.discipline_id
),
operation_totals AS (
    SELECT
        *,
        SUM(points_in_total) OVER (
            PARTITION BY student_id
        ) AS student_total_points,
        COUNT(*) FILTER (
            WHERE status = 'Завершено' AND grade IS NOT NULL
        ) OVER (
            PARTITION BY student_id
        ) AS student_graded_completed_count
    FROM operation_points
)
SELECT
    student_id,
    last_name,
    first_name,
    discipline_title,
    register_date,
    status,
    grade,
    points_in_total,
    student_graded_completed_count,
    student_total_points,
    ROUND(
        100::numeric * points_in_total / NULLIF(student_total_points, 0),
        2
    ) AS contribution_percent
FROM operation_totals
ORDER BY student_id, register_date, discipline_id;

-- 2.1. Операционное представление.
-- Единый журнал успеваемости: студент, учебная группа, факультет,
-- дисциплина, преподаватель, дата регистрации, статус и оценка.

CREATE OR REPLACE VIEW v_student_academic_log AS
SELECT
    s.id AS student_id,
    CONCAT_WS(' ', s.last_name, s.first_name) AS student_full_name,
    COALESCE(g.name, 'Без группы') AS group_name,
    COALESCE(f.name, 'Без факультета') AS faculty_name,
    r.discipline_id,
    d.title AS discipline_title,
    r.teacher_id,
    CASE
        WHEN t.id IS NULL THEN NULL
        ELSE CONCAT_WS(' ', t.last_name, t.first_name)
    END AS teacher_full_name,
    r.register_date,
    r.status,
    r.grade
FROM students AS s
LEFT JOIN groups AS g
    ON g.id = s.group_id
LEFT JOIN faculties AS f
    ON f.id = g.faculty_id
LEFT JOIN register AS r
    ON r.student_id = s.id
LEFT JOIN discipline AS d
    ON d.id = r.discipline_id
LEFT JOIN teachers AS t
    ON t.id = r.teacher_id;

SELECT *
FROM v_student_academic_log
ORDER BY student_id, register_date, discipline_id;

-- Демонстрация актуальности обычного VIEW.
SELECT student_id, discipline_title, status, grade
FROM v_student_academic_log
WHERE student_id = 1 AND discipline_id = 1;

BEGIN;
UPDATE register
SET grade = CASE WHEN grade = 5 THEN 4 ELSE 5 END
WHERE student_id = 1 AND discipline_id = 1;

SELECT student_id, discipline_title, status, grade
FROM v_student_academic_log
WHERE student_id = 1 AND discipline_id = 1;
ROLLBACK;

SELECT student_id, discipline_title, status, grade
FROM v_student_academic_log
WHERE student_id = 1 AND discipline_id = 1;


-- 2.2. Аналитическое представление.
-- Представление v_student_group_rating создано в задании 1.1.
-- Выводятся студенты из верхней части рейтинга со средним баллом не ниже 4.

SELECT
    group_name,
    place_in_group,
    student_id,
    last_name,
    first_name,
    avg_grade,
    graded_disciplines_count
FROM v_student_group_rating
WHERE place_in_group <= 3
  AND avg_grade >= 4.00
ORDER BY group_name, place_in_group, student_id;


-- 2.3. Изменяемое простое представление с WITH CHECK OPTION.

CREATE OR REPLACE VIEW v_register_in_progress AS
SELECT
    student_id,
    discipline_id,
    teacher_id,
    register_date,
    status,
    grade
FROM register
WHERE status = 'В процессе'
WITH LOCAL CHECK OPTION;

-- Успешное изменение через представление.
-- У тестовой записи (student_id = 1, discipline_id = 5) статус «В процессе».
-- Меняется дата, при этом условие представления остаётся истинным.
BEGIN;
UPDATE v_register_in_progress
SET register_date = register_date + 1
WHERE student_id = 1 AND discipline_id = 5;

SELECT *
FROM v_register_in_progress
WHERE student_id = 1 AND discipline_id = 5;
ROLLBACK;

-- Неуспешное изменение через представление.
-- Попытка сменить статус на «Завершено» должна быть отклонена,
-- так как строка перестанет соответствовать условию status = 'В процессе'.
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM v_register_in_progress
        WHERE student_id = 1 AND discipline_id = 5
    ) THEN
        BEGIN
            UPDATE v_register_in_progress
            SET status = 'Завершено'
            WHERE student_id = 1 AND discipline_id = 5;
            RAISE EXCEPTION 'Ожидаемое ограничение WITH CHECK OPTION не сработало';
        EXCEPTION
            WHEN SQLSTATE '44000' THEN
                RAISE NOTICE 'Ожидаемый результат: изменение отклонено WITH CHECK OPTION';
        END;
    ELSE
        RAISE NOTICE 'Тестовая запись (student_id = 1, discipline_id = 5) не найдена. Проверьте data.sql';
    END IF;
END;
$$;

-- Ежемесячная статистика регистраций по факультетам.

DROP MATERIALIZED VIEW IF EXISTS mv_faculty_monthly_performance;

CREATE MATERIALIZED VIEW mv_faculty_monthly_performance AS
SELECT
    f.id AS faculty_id,
    COALESCE(f.name, 'Без факультета') AS faculty_name,
    DATE_TRUNC('month', r.register_date)::date AS report_month,
    COUNT(*) AS registrations_total,
    COUNT(*) FILTER (
        WHERE r.status = 'Завершено'
    ) AS completed_count,
    COUNT(*) FILTER (
        WHERE r.status = 'В процессе'
    ) AS in_progress_count,
    COUNT(*) FILTER (
        WHERE r.status = 'Отменено'
    ) AS cancelled_count,
    COUNT(*) FILTER (
        WHERE r.status = 'Завершено' AND r.grade IS NOT NULL
    ) AS graded_completed_count,
    COUNT(DISTINCT r.student_id) AS students_count,
    ROUND(
        (AVG(r.grade) FILTER (WHERE r.status = 'Завершено'))::numeric,
        2
    ) AS average_completed_grade,
    MIN(r.grade) FILTER (
        WHERE r.status = 'Завершено'
    ) AS min_completed_grade,
    MAX(r.grade) FILTER (
        WHERE r.status = 'Завершено'
    ) AS max_completed_grade
FROM register AS r
JOIN students AS s
    ON s.id = r.student_id
LEFT JOIN groups AS g
    ON g.id = s.group_id
LEFT JOIN faculties AS f
    ON f.id = g.faculty_id
GROUP BY
    f.id,
    COALESCE(f.name, 'Без факультета'),
    DATE_TRUNC('month', r.register_date)::date;

CREATE INDEX idx_mv_faculty_monthly_performance
    ON mv_faculty_monthly_performance (report_month, faculty_id);

SELECT *
FROM mv_faculty_monthly_performance
ORDER BY report_month, faculty_name;


REFRESH MATERIALIZED VIEW mv_faculty_monthly_performance;

SELECT *
FROM mv_faculty_monthly_performance
ORDER BY report_month, faculty_name;
