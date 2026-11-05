-- 2.1. Многотaбличные запросы
-- Запрос 1: Подробная информация
SELECT s.last_name AS "Студент", g.name AS "Группа", d.title AS "Дисциплина", t.last_name AS "Преподаватель", r.grade AS "Оценка"
FROM students s
JOIN groups g ON s.group_id = g.id
JOIN register r ON s.id = r.student_id
JOIN discipline d ON r.discipline_id = d.id
JOIN teachers t ON r.teacher_id = t.id
LIMIT 10;

-- Запрос 2: Объекты без связанных записей
SELECT t.first_name AS "Имя", t.last_name AS "Фамилия", td.discipline_id
FROM teachers t
LEFT JOIN teacher_discipline td ON t.id = td.teacher_id
WHERE td.discipline_id IS NULL;

-- Запрос 3: Перечень по нескольким условиям
SELECT s.last_name AS "Студент", d.title AS "Дисциплина", r.grade AS "Оценка"
FROM students s
JOIN groups g ON s.group_id = g.id
JOIN register r ON s.id = r.student_id
JOIN discipline d ON r.discipline_id = d.id
WHERE g.name = 'ИТ-101' AND d.title = 'Базы данных' AND r.grade = 5;

-- 2.2. Агрегация и группировка
-- Запрос 1: Количество по группам
SELECT g.name AS "Группа", COUNT(*) AS "Кол-во студентов"
FROM groups g
LEFT JOIN students s ON g.id = s.group_id
GROUP BY g.name;

-- Запрос 2: Расчет средних с HAVING
SELECT d.title AS "Дисциплина", ROUND(AVG(r.grade), 2) AS "Ср. балл", COUNT(*) AS "Сдавало"
FROM discipline d
JOIN register r ON d.id = r.discipline_id
WHERE r.grade IS NOT NULL
GROUP BY d.title
HAVING AVG(r.grade) > 3.5 AND COUNT(*) > 2;

-- Запрос 3: Сравнение MIN/MAX/AVG по категориям
SELECT t.last_name AS "Преподаватель", MIN(r.grade) AS "Мин. оценка", MAX(r.grade) AS "Макс. оценка", ROUND(AVG(r.grade), 2) AS "Ср. оценка"
FROM teachers t
JOIN register r ON t.id = r.teacher_id
GROUP BY t.last_name;

-- ЧАСТЬ 3. ПОДЗАПРОСЫ
-- 3.1. Сравнение с вычисляемым показателем
SELECT s.last_name AS "Фамилия", d.title AS "Дисциплина", r.grade AS "Оценка"
FROM students s
JOIN register r ON s.id = r.student_id
JOIN discipline d ON r.discipline_id = d.id
WHERE r.grade > (SELECT AVG(r2.grade) FROM register r2 WHERE r2.discipline_id = r.discipline_id);

-- 3.2. Проверка существования (EXISTS)
SELECT t.first_name AS "Имя", t.last_name AS "Фамилия"
FROM teachers t
WHERE EXISTS (
    SELECT 1 FROM register r WHERE r.teacher_id = t.id AND r.grade = 5
);

-- 3.3. Поиск отсутствующих событий (NOT EXISTS)
SELECT s.first_name AS "Имя", s.last_name AS "Фамилия"
FROM students s
WHERE NOT EXISTS (
    SELECT 1 FROM register r WHERE r.student_id = s.id AND r.grade IS NOT NULL
);

-- 3.4. Коррелированный подзапрос
SELECT s.last_name AS "Студент", 
    (SELECT g.name FROM groups g WHERE g.id = s.group_id) AS "Группа",
    (SELECT ROUND(AVG(r.grade), 2) FROM register r WHERE r.student_id = s.id) AS "Ср. балл"
FROM students s;

-- ЧАСТЬ 4. КОМПЛЕКСНЫЙ АНАЛИТИЧЕСКИЙ ОТЧЕТ (CTE)
-- Отчет: Название факультета, всего студентов, сколько имеют долги (без оценки), средний балл факультета
WITH StudentStats AS (
    SELECT 
        s.id AS student_id,
        g.faculty_id,
        COUNT(CASE WHEN r.grade IS NULL AND r.status != 'Отменено' THEN 1 END) AS debts_count,
        AVG(r.grade) AS avg_grade
    FROM students s
    JOIN groups g ON s.group_id = g.id
    LEFT JOIN register r ON s.id = r.student_id
    GROUP BY s.id, g.faculty_id
),
FacultyStats AS (
    SELECT 
        f.name AS faculty_name,
        COUNT(*) AS total_students,
        SUM(CASE WHEN ss.debts_count > 0 THEN 1 ELSE 0 END) AS students_with_debts,
        ROUND(AVG(ss.avg_grade), 2) AS faculty_avg_grade
    FROM faculties f
    LEFT JOIN StudentStats ss ON f.id = ss.faculty_id
    GROUP BY f.name
)
SELECT 
    faculty_name AS "Факультет",
    total_students AS "Всего студентов",
    students_with_debts AS "Студентов с долгами",
    COALESCE(faculty_avg_grade, 0.00) AS "Средний балл"
FROM FacultyStats;