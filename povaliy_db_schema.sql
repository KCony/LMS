
-- Создание базы данных
CREATE DATABASE "DiaryApp"
    WITH
    OWNER = andreypovaliy
    ENCODING = 'UTF8'
    TABLESPACE = pg_default
    CONNECTION LIMIT = 1
    IS_TEMPLATE = False;
    
-- Подключение к базе данных
\c DiaryApp


-- Создание пользовательского типа ENUM для ролей

CREATE TYPE user_role AS ENUM ('teacher', 'student');


-- Создание таблицы для пользователей

CREATE TABLE users (
    user_id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role user_role NOT NULL
);


-- Создание таблицы для заданий

CREATE TABLE assignments (
    assignment_id SERIAL PRIMARY KEY,
    title VARCHAR(100) NOT NULL,
    description TEXT,
    deadline TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);


-- Создание таблицы для сдачи заданий

CREATE TABLE submissions (
    submission_id SERIAL PRIMARY KEY,
    student_id INT REFERENCES users(user_id),
    assignment_id INT REFERENCES assignments(assignment_id),
    submission_text TEXT,
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    grade INT CHECK (grade BETWEEN 1 AND 5),
    grade_comment TEXT,
    UNIQUE (student_id, assignment_id)
);


-- Создание таблицы для отслеживания посещаемости

CREATE TABLE attendance (
    attendance_id SERIAL PRIMARY KEY,
    student_id INT REFERENCES users(user_id),
    date DATE NOT NULL,
    present BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (student_id, date)
);



-- создать схему
CREATE SCHEMA IF NOT EXISTS "DiaryAppDetails"
    AUTHORIZATION  andreypovaliy;
-- Функции проверки прав доступа

CREATE OR REPLACE FUNCTION check_permission_teacher(user_id INT) RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (SELECT 1 FROM users WHERE user_id = $1 AND role = 'teacher');
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION check_permission_student(user_id INT) RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (SELECT 1 FROM users WHERE user_id = $1 AND role = 'student');
END;
$$ LANGUAGE plpgsql;


-- Функция для получения списка заданий для учителя

CREATE OR REPLACE FUNCTION get_assignments_for_teacher(teacher_id INT)
RETURNS TABLE(assignment_id INT, title VARCHAR(100), description TEXT, deadline TIMESTAMP) AS $$
BEGIN
    IF NOT check_permission_teacher(teacher_id) THEN
        RAISE EXCEPTION 'Access denied: user % is not a teacher', teacher_id;
    END IF;

    RETURN QUERY
        SELECT a.assignment_id, a.title, a.description, a.deadline
        FROM assignments a;
END;
$$ LANGUAGE plpgsql;


-- Функция для получения списка заданий для студента

CREATE OR REPLACE FUNCTION get_assignments_for_student(student_id INT)
RETURNS TABLE(assignment_id INT, title VARCHAR(100), submission_text TEXT,
              submitted_at TIMESTAMP, grade INT, grade_comment TEXT) AS $$
BEGIN
    IF NOT check_permission_student(student_id) THEN
        RAISE EXCEPTION 'Access denied: user % is not a student', student_id;
    END IF;

    RETURN QUERY
        SELECT a.assignment_id, a.title, s.submission_text, s.submitted_at,
               s.grade, s.grade_comment
        FROM assignments a
        LEFT JOIN submissions s
               ON a.assignment_id = s.assignment_id
              AND s.student_id = student_id;
END;
$$ LANGUAGE plpgsql;


-- Функция для получения списка посещаемости для учителя

CREATE OR REPLACE FUNCTION get_attendance_for_teacher(teacher_id INT)
RETURNS TABLE(student_id INT, student_name VARCHAR(50), date DATE, present BOOLEAN) AS $$
BEGIN
    IF NOT check_permission_teacher(teacher_id) THEN
        RAISE EXCEPTION 'Access denied: user % is not a teacher', teacher_id;
    END IF;

    RETURN QUERY
        SELECT u.user_id, u.username, a.date, a.present
        FROM attendance a
        JOIN users u ON a.student_id = u.user_id;
END;
$$ LANGUAGE plpgsql;


-- Функция для получения списка посещаемости для студента

CREATE OR REPLACE FUNCTION get_attendance_for_student(p_student_id INT)
RETURNS TABLE(student_id INT, student_name VARCHAR(50), date DATE, present BOOLEAN) AS $$
BEGIN
    IF NOT check_permission_student(p_student_id) THEN
        RAISE EXCEPTION 'Access denied: user % is not a student', p_student_id;
    END IF;

    RETURN QUERY
        SELECT a.student_id, u.username, a.date, a.present
        FROM attendance a
        JOIN users u ON a.student_id = u.user_id
        WHERE a.student_id = p_student_id;
END;
$$ LANGUAGE plpgsql;


-- Функция для сдачи задания студентом

CREATE OR REPLACE FUNCTION submit_assignment(
    p_student_id INT,
    p_assignment_id INT,
    p_submission_text TEXT
) RETURNS VOID AS $$
BEGIN
    IF NOT check_permission_student(p_student_id) THEN
        RAISE EXCEPTION 'Access denied: user % is not a student', p_student_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM assignments WHERE assignment_id = p_assignment_id) THEN
        RAISE EXCEPTION 'Assignment % does not exist', p_assignment_id;
    END IF;

    INSERT INTO submissions (student_id, assignment_id, submission_text)
    VALUES (p_student_id, p_assignment_id, p_submission_text)
    ON CONFLICT (student_id, assignment_id)
    DO UPDATE SET submission_text = EXCLUDED.submission_text,
                  submitted_at    = CURRENT_TIMESTAMP;
END;
$$ LANGUAGE plpgsql;


-- Функция для выставления оценки преподавателем

CREATE OR REPLACE FUNCTION grade_submission(
    p_teacher_id INT,
    p_submission_id INT,
    p_grade INT,
    p_comment TEXT
) RETURNS VOID AS $$
BEGIN
    IF NOT check_permission_teacher(p_teacher_id) THEN
        RAISE EXCEPTION 'Access denied: user % is not a teacher', p_teacher_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM submissions WHERE submission_id = p_submission_id) THEN
        RAISE EXCEPTION 'Submission % does not exist', p_submission_id;
    END IF;

    UPDATE submissions
       SET grade = p_grade,
           grade_comment = p_comment
     WHERE submission_id = p_submission_id;
END;
$$ LANGUAGE plpgsql;


-- Функция для отметки посещаемости преподавателем

CREATE OR REPLACE FUNCTION mark_attendance(
    p_teacher_id INT,
    p_student_id INT,
    p_date DATE,
    p_present BOOLEAN
) RETURNS VOID AS $$
BEGIN
    IF NOT check_permission_teacher(p_teacher_id) THEN
        RAISE EXCEPTION 'Access denied: user % is not a teacher', p_teacher_id;
    END IF;

    IF NOT check_permission_student(p_student_id) THEN
        RAISE EXCEPTION 'User % is not a student', p_student_id;
    END IF;

    INSERT INTO attendance (student_id, date, present)
    VALUES (p_student_id, p_date, p_present)
    ON CONFLICT (student_id, date)
    DO UPDATE SET present = EXCLUDED.present;
END;
$$ LANGUAGE plpgsql;


-- Создание триггера, где нельзя сдавать после конечной даты
CREATE OR REPLACE FUNCTION trg_submissions_check_deadline()
RETURNS TRIGGER AS $$
DECLARE
    v_deadline TIMESTAMP;
BEGIN
    SELECT deadline INTO v_deadline
      FROM assignments
     WHERE assignment_id = NEW.assignment_id;

    IF v_deadline IS NOT NULL AND CURRENT_TIMESTAMP > v_deadline THEN
        RAISE EXCEPTION 'Assignment % is past its deadline (%)',
            NEW.assignment_id, v_deadline;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER submissions_check_deadline
BEFORE INSERT OR UPDATE OF submission_text ON submissions
FOR EACH ROW
EXECUTE FUNCTION trg_submissions_check_deadline();