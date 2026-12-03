SELECT d.title AS "Дисциплина", r.teacher_id AS "Препод", COUNT(r.student_id) AS "Кол-во студентов", ROUND(AVG(r.grade), 2) AS "Ср. балл",
 (SELECT ROUND(AVG(r1.grade), 2) FROM discipline d1 JOIN register r1 ON d1.id = r1.discipline_id WHERE d1.semester = 3) - ROUND(AVG(r.grade), 2) AS "Разница"
FROM discipline d
JOIN teacher_discipline td ON d.id = td.discipline_id
JOIN register r ON d.id = r.discipline_id
WHERE d.semester = 3
GROUP BY d.title, r.teacher_id;