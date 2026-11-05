-- 1. Добавление новой сущности и связанных записей
INSERT INTO students (first_name, last_name, birth_date, email) 
VALUES ('Новый', 'Студент', '2006-05-05', 'new@example.com');

INSERT INTO register (student_id, discipline_id, teacher_id, register_date, status) 
VALUES ((SELECT MAX(id) FROM students), 1, 1, '2024-11-15', 'В процессе');

-- 2. Изменение состояния существующей операции
UPDATE register 
SET status = 'Завершено', grade = 5 
WHERE student_id = 1 AND discipline_id = 1;

-- 3. Массовое изменение нескольких записей по условию
UPDATE register 
SET grade = 5 
WHERE student_id IN (SELECT id FROM students WHERE group_id = 1) AND discipline_id = 1;

-- 4. Удаление записи с учётом ограничений целостности
DELETE FROM register WHERE student_id = (SELECT MAX(id) FROM students);
DELETE FROM students WHERE email = 'new@example.com';

-- 5. Демонстрация отмены изменений (ROLLBACK)
BEGIN;
DELETE FROM register WHERE status = 'Отменено';
SELECT COUNT(*) FROM register WHERE status = 'Отменено';
ROLLBACK;
SELECT COUNT(*) FROM register WHERE status = 'Отменено';