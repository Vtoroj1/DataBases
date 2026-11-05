BEGIN;
CREATE TABLE teacher_discipline (
    teacher_id BIGINT NOT NULL REFERENCES teachers(id) ON DELETE CASCADE,
    discipline_id BIGINT NOT NULL REFERENCES discipline(id) ON DELETE CASCADE,
    PRIMARY KEY (teacher_id, discipline_id)
);

INSERT INTO teacher_discipline (teacher_id, discipline_id)
SELECT teacher_id, id 
FROM discipline 
WHERE teacher_id IS NOT NULL;

ALTER TABLE discipline DROP COLUMN teacher_id;

ALTER TABLE register ADD COLUMN teacher_id BIGINT;

UPDATE register
SET teacher_id = (
    SELECT teacher_discipline.teacher_id 
    FROM teacher_discipline
    WHERE teacher_discipline.discipline_id = register.discipline_id 
    LIMIT 1
)
WHERE register.teacher_id IS NULL;

ALTER TABLE register ALTER COLUMN teacher_id SET NOT NULL;

ALTER TABLE register ADD CONSTRAINT teacher_discipline_fk
FOREIGN KEY (teacher_id, discipline_id) REFERENCES teacher_discipline(teacher_id, discipline_id)
ON DELETE CASCADE;

COMMIT;