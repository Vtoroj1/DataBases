INSERT INTO faculties (name, rector) VALUES
('Факультет информационных технологий', 'Иванов И.И.'), ('Факультет экономики', 'Петров П.П.');

INSERT INTO groups (name, faculty_id, course_number, students_count) VALUES
('ИТ-101', 1, 1, 25), ('ИТ-201', 1, 2, 20), ('ЭК-101', 2, 1, 30);

INSERT INTO students (first_name, last_name, birth_date, email, group_id)
SELECT 
    'Имя_' || i, 
    'Фамилия_' || i, 
    '2005-01-01'::DATE + (i * 10), 
    'student' || i || '@example.com', 
    CASE WHEN i % 10 = 0 THEN NULL ELSE (i % 3) + 1 END
FROM generate_series(1, 30) AS i;

INSERT INTO teachers (first_name, last_name, email, degree, department)
SELECT 
    'Препод_Имя_' || i, 
    'Препод_Фам_' || i, 
    'teacher' || i || '@example.com', 
    CASE WHEN i % 2 = 0 THEN 'Доцент' ELSE 'Профессор' END,
    'Кафедра №' || i
FROM generate_series(1, 10) AS i;

INSERT INTO discipline (title, semester) VALUES
('Базы данных', 3), ('Матанализ', 1), ('Философия', 2),
('Программирование', 2), ('Экономика', 1), ('История', 1);

INSERT INTO teacher_discipline (teacher_id, discipline_id) VALUES
(1,1), (2,1),
(3,2), (4,3), (5,4), (6,5), (7,6); 

INSERT INTO register (student_id, discipline_id, teacher_id, grade, register_date, status)
SELECT 
    ((i - 1) / 6) + 1 AS student_id,
    ((i - 1) % 6) + 1 AS discipline_id,
    (
        SELECT td.teacher_id 
        FROM teacher_discipline td 
        WHERE td.discipline_id = ((i - 1) % 6) + 1 
        LIMIT 1
    ) AS teacher_id,
    
    CASE 
        WHEN i % 5 = 0 THEN NULL
        WHEN i % 4 = 0 THEN 2
        ELSE (i % 3) + 3 
    END AS grade,
    
    '2024-09-01'::DATE + (i % 90) AS register_date,
    
    CASE 
        WHEN i % 5 = 0 THEN 'В процессе'
        WHEN i % 7 = 0 THEN 'Отменено'
        ELSE 'Завершено'
    END AS status
FROM generate_series(1, 70) AS i;