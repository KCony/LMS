--
-- PostgreSQL database dump
--

\restrict EXeFUJBuWbpVtykUIyqjCwCDhlBHgpKoAplsZlbBjz9ozoiih5eHVLAUwZHs0v4

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

-- Started on 2026-12-28 17:50:58

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- TOC entry 243 (class 1255 OID 17197)
-- Name: archive_course_data(integer); Type: PROCEDURE; Schema: public; Owner: postgres
--

CREATE PROCEDURE public.archive_course_data(IN p_course_id integer)
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO submissions_archive (id, assignment_id, student_id, answer_link, grade, teacher_comment)
    SELECT s.id, s.assignment_id, s.student_id, s.answer_link, s.grade, s.teacher_comment
    FROM submissions s
    JOIN assignments a ON s.assignment_id = a.id
    WHERE a.course_id = p_course_id
    ON CONFLICT (id) DO NOTHING;

    DELETE FROM submissions
    WHERE assignment_id IN (SELECT id FROM assignments WHERE course_id = p_course_id);

    UPDATE courses SET is_archived = TRUE WHERE id = p_course_id;
END;
$$;


ALTER PROCEDURE public.archive_course_data(IN p_course_id integer) OWNER TO postgres;

--
-- TOC entry 244 (class 1255 OID 17214)
-- Name: fn_log_submission_changes(); Type: FUNCTION; Schema: public; Owner: postgres
--

CREATE FUNCTION public.fn_log_submission_changes() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    INSERT INTO audit_log (table_name, record_id, action_type, old_data, new_data)
    VALUES (
        'submissions',
        COALESCE(NEW.id, OLD.id),
        TG_OP,
        CASE WHEN TG_OP = 'INSERT' THEN NULL ELSE row_to_json(OLD)::TEXT END,
        CASE WHEN TG_OP = 'DELETE' THEN NULL ELSE row_to_json(NEW)::TEXT END
    );
    RETURN COALESCE(NEW, OLD);
END;
$$;


ALTER FUNCTION public.fn_log_submission_changes() OWNER TO postgres;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 238 (class 1259 OID 17157)
-- Name: appeals; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.appeals (
    id integer NOT NULL,
    submission_id integer NOT NULL,
    student_id integer NOT NULL,
    reason text NOT NULL,
    status character varying(20) DEFAULT 'open'::character varying NOT NULL,
    teacher_response text,
    created_at timestamp without time zone DEFAULT now() NOT NULL,
    CONSTRAINT appeals_status_check CHECK (((status)::text = ANY ((ARRAY['open'::character varying, 'approved'::character varying, 'rejected'::character varying])::text[])))
);


ALTER TABLE public.appeals OWNER TO postgres;

--
-- TOC entry 237 (class 1259 OID 17156)
-- Name: appeals_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.appeals_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.appeals_id_seq OWNER TO postgres;

--
-- TOC entry 5050 (class 0 OID 0)
-- Dependencies: 237
-- Name: appeals_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.appeals_id_seq OWNED BY public.appeals.id;


--
-- TOC entry 234 (class 1259 OID 17107)
-- Name: assignments; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.assignments (
    id integer NOT NULL,
    course_id integer NOT NULL,
    title character varying(150) NOT NULL,
    description text,
    deadline date NOT NULL
);


ALTER TABLE public.assignments OWNER TO postgres;

--
-- TOC entry 233 (class 1259 OID 17106)
-- Name: assignments_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.assignments_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.assignments_id_seq OWNER TO postgres;

--
-- TOC entry 5053 (class 0 OID 0)
-- Dependencies: 233
-- Name: assignments_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.assignments_id_seq OWNED BY public.assignments.id;


--
-- TOC entry 232 (class 1259 OID 17083)
-- Name: attendance; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.attendance (
    id integer NOT NULL,
    lesson_id integer NOT NULL,
    student_id integer NOT NULL,
    is_present boolean DEFAULT false NOT NULL
);


ALTER TABLE public.attendance OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 17082)
-- Name: attendance_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.attendance_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.attendance_id_seq OWNER TO postgres;

--
-- TOC entry 5056 (class 0 OID 0)
-- Dependencies: 231
-- Name: attendance_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.attendance_id_seq OWNED BY public.attendance.id;


--
-- TOC entry 241 (class 1259 OID 17199)
-- Name: audit_log; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.audit_log (
    id integer NOT NULL,
    table_name character varying(50) NOT NULL,
    record_id integer NOT NULL,
    action_type character varying(20) NOT NULL,
    old_data text,
    new_data text,
    changed_by character varying(50) DEFAULT CURRENT_USER,
    changed_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.audit_log OWNER TO postgres;

--
-- TOC entry 240 (class 1259 OID 17198)
-- Name: audit_log_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.audit_log_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.audit_log_id_seq OWNER TO postgres;

--
-- TOC entry 5059 (class 0 OID 0)
-- Dependencies: 240
-- Name: audit_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.audit_log_id_seq OWNED BY public.audit_log.id;


--
-- TOC entry 224 (class 1259 OID 17005)
-- Name: course_resources; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.course_resources (
    id integer NOT NULL,
    course_id integer NOT NULL,
    title character varying(150) NOT NULL,
    resource_type character varying(50) NOT NULL,
    resource_url text NOT NULL
);


ALTER TABLE public.course_resources OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 17004)
-- Name: course_resources_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.course_resources_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.course_resources_id_seq OWNER TO postgres;

--
-- TOC entry 5062 (class 0 OID 0)
-- Dependencies: 223
-- Name: course_resources_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.course_resources_id_seq OWNED BY public.course_resources.id;


--
-- TOC entry 222 (class 1259 OID 16992)
-- Name: courses; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.courses (
    id integer NOT NULL,
    title character varying(150) NOT NULL,
    description text,
    is_archived boolean DEFAULT false NOT NULL
);


ALTER TABLE public.courses OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 16991)
-- Name: courses_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.courses_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.courses_id_seq OWNER TO postgres;

--
-- TOC entry 5065 (class 0 OID 0)
-- Dependencies: 221
-- Name: courses_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.courses_id_seq OWNED BY public.courses.id;


--
-- TOC entry 228 (class 1259 OID 17045)
-- Name: group_students; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.group_students (
    id integer NOT NULL,
    group_id integer NOT NULL,
    student_id integer NOT NULL
);


ALTER TABLE public.group_students OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 17044)
-- Name: group_students_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.group_students_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.group_students_id_seq OWNER TO postgres;

--
-- TOC entry 5068 (class 0 OID 0)
-- Dependencies: 227
-- Name: group_students_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.group_students_id_seq OWNED BY public.group_students.id;


--
-- TOC entry 226 (class 1259 OID 17024)
-- Name: groups; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.groups (
    id integer NOT NULL,
    course_id integer NOT NULL,
    teacher_id integer NOT NULL,
    group_name character varying(50) NOT NULL
);


ALTER TABLE public.groups OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 17023)
-- Name: groups_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.groups_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.groups_id_seq OWNER TO postgres;

--
-- TOC entry 5071 (class 0 OID 0)
-- Dependencies: 225
-- Name: groups_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.groups_id_seq OWNED BY public.groups.id;


--
-- TOC entry 230 (class 1259 OID 17067)
-- Name: lessons; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lessons (
    id integer NOT NULL,
    group_id integer NOT NULL,
    topic character varying(150) NOT NULL,
    lesson_date date NOT NULL
);


ALTER TABLE public.lessons OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 17066)
-- Name: lessons_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.lessons_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.lessons_id_seq OWNER TO postgres;

--
-- TOC entry 5074 (class 0 OID 0)
-- Dependencies: 229
-- Name: lessons_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.lessons_id_seq OWNED BY public.lessons.id;


--
-- TOC entry 236 (class 1259 OID 17126)
-- Name: submissions; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.submissions (
    id integer NOT NULL,
    assignment_id integer NOT NULL,
    student_id integer NOT NULL,
    answer_link text NOT NULL,
    status character varying(20) DEFAULT 'submitted'::character varying NOT NULL,
    grade integer,
    rubric text,
    attachment_url text,
    teacher_comment text,
    is_published boolean DEFAULT false NOT NULL,
    CONSTRAINT submissions_grade_check CHECK (((grade >= 2) AND (grade <= 5))),
    CONSTRAINT submissions_status_check CHECK (((status)::text = ANY ((ARRAY['submitted'::character varying, 'checked'::character varying])::text[])))
);


ALTER TABLE public.submissions OWNER TO postgres;

--
-- TOC entry 220 (class 1259 OID 16977)
-- Name: users; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.users (
    id integer NOT NULL,
    full_name character varying(150) NOT NULL,
    role character varying(20) NOT NULL,
    login character varying(50) NOT NULL,
    password_hash character varying(255) NOT NULL,
    email character varying(100),
    github_url character varying(255),
    CONSTRAINT users_role_check CHECK (((role)::text = ANY ((ARRAY['student'::character varying, 'teacher'::character varying])::text[])))
);


ALTER TABLE public.users OWNER TO postgres;

--
-- TOC entry 242 (class 1259 OID 17225)
-- Name: student_rating_view; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.student_rating_view AS
 SELECT u.id AS student_id,
    u.full_name,
    g.group_name,
    c.title AS course_title,
    round(avg(s.grade) FILTER (WHERE (s.is_published = true)), 2) AS avg_published_grade,
    count(a.id) FILTER (WHERE (a.is_present = true)) AS lessons_attended
   FROM (((((((public.users u
     JOIN public.group_students gs ON ((u.id = gs.student_id)))
     JOIN public.groups g ON ((gs.group_id = g.id)))
     JOIN public.courses c ON ((g.course_id = c.id)))
     LEFT JOIN public.assignments asg ON ((asg.course_id = c.id)))
     LEFT JOIN public.submissions s ON (((s.assignment_id = asg.id) AND (s.student_id = u.id))))
     LEFT JOIN public.lessons l ON ((l.group_id = g.id)))
     LEFT JOIN public.attendance a ON (((a.lesson_id = l.id) AND (a.student_id = u.id))))
  WHERE ((u.role)::text = 'student'::text)
  GROUP BY u.id, u.full_name, g.group_name, c.title;


ALTER VIEW public.student_rating_view OWNER TO postgres;

--
-- TOC entry 239 (class 1259 OID 17184)
-- Name: submissions_archive; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.submissions_archive (
    id integer NOT NULL,
    assignment_id integer NOT NULL,
    student_id integer NOT NULL,
    answer_link text NOT NULL,
    grade integer,
    teacher_comment text,
    archived_at timestamp without time zone DEFAULT now() NOT NULL
);


ALTER TABLE public.submissions_archive OWNER TO postgres;

--
-- TOC entry 235 (class 1259 OID 17125)
-- Name: submissions_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.submissions_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.submissions_id_seq OWNER TO postgres;

--
-- TOC entry 5079 (class 0 OID 0)
-- Dependencies: 235
-- Name: submissions_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.submissions_id_seq OWNED BY public.submissions.id;


--
-- TOC entry 219 (class 1259 OID 16976)
-- Name: users_id_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

CREATE SEQUENCE public.users_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


ALTER SEQUENCE public.users_id_seq OWNER TO postgres;

--
-- TOC entry 5081 (class 0 OID 0)
-- Dependencies: 219
-- Name: users_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: postgres
--

ALTER SEQUENCE public.users_id_seq OWNED BY public.users.id;


--
-- TOC entry 4828 (class 2604 OID 17160)
-- Name: appeals id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.appeals ALTER COLUMN id SET DEFAULT nextval('public.appeals_id_seq'::regclass);


--
-- TOC entry 4824 (class 2604 OID 17110)
-- Name: assignments id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.assignments ALTER COLUMN id SET DEFAULT nextval('public.assignments_id_seq'::regclass);


--
-- TOC entry 4822 (class 2604 OID 17086)
-- Name: attendance id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.attendance ALTER COLUMN id SET DEFAULT nextval('public.attendance_id_seq'::regclass);


--
-- TOC entry 4832 (class 2604 OID 17202)
-- Name: audit_log id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.audit_log ALTER COLUMN id SET DEFAULT nextval('public.audit_log_id_seq'::regclass);


--
-- TOC entry 4818 (class 2604 OID 17008)
-- Name: course_resources id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.course_resources ALTER COLUMN id SET DEFAULT nextval('public.course_resources_id_seq'::regclass);


--
-- TOC entry 4816 (class 2604 OID 16995)
-- Name: courses id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.courses ALTER COLUMN id SET DEFAULT nextval('public.courses_id_seq'::regclass);


--
-- TOC entry 4820 (class 2604 OID 17048)
-- Name: group_students id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_students ALTER COLUMN id SET DEFAULT nextval('public.group_students_id_seq'::regclass);


--
-- TOC entry 4819 (class 2604 OID 17027)
-- Name: groups id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.groups ALTER COLUMN id SET DEFAULT nextval('public.groups_id_seq'::regclass);


--
-- TOC entry 4821 (class 2604 OID 17070)
-- Name: lessons id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lessons ALTER COLUMN id SET DEFAULT nextval('public.lessons_id_seq'::regclass);


--
-- TOC entry 4825 (class 2604 OID 17129)
-- Name: submissions id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.submissions ALTER COLUMN id SET DEFAULT nextval('public.submissions_id_seq'::regclass);


--
-- TOC entry 4815 (class 2604 OID 16980)
-- Name: users id; Type: DEFAULT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users ALTER COLUMN id SET DEFAULT nextval('public.users_id_seq'::regclass);


--
-- TOC entry 4868 (class 2606 OID 17173)
-- Name: appeals appeals_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.appeals
    ADD CONSTRAINT appeals_pkey PRIMARY KEY (id);


--
-- TOC entry 4862 (class 2606 OID 17118)
-- Name: assignments assignments_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.assignments
    ADD CONSTRAINT assignments_pkey PRIMARY KEY (id);


--
-- TOC entry 4858 (class 2606 OID 17093)
-- Name: attendance attendance_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT attendance_pkey PRIMARY KEY (id);


--
-- TOC entry 4872 (class 2606 OID 17213)
-- Name: audit_log audit_log_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT audit_log_pkey PRIMARY KEY (id);


--
-- TOC entry 4848 (class 2606 OID 17017)
-- Name: course_resources course_resources_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.course_resources
    ADD CONSTRAINT course_resources_pkey PRIMARY KEY (id);


--
-- TOC entry 4846 (class 2606 OID 17003)
-- Name: courses courses_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.courses
    ADD CONSTRAINT courses_pkey PRIMARY KEY (id);


--
-- TOC entry 4852 (class 2606 OID 17053)
-- Name: group_students group_students_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_students
    ADD CONSTRAINT group_students_pkey PRIMARY KEY (id);


--
-- TOC entry 4850 (class 2606 OID 17033)
-- Name: groups groups_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.groups
    ADD CONSTRAINT groups_pkey PRIMARY KEY (id);


--
-- TOC entry 4856 (class 2606 OID 17076)
-- Name: lessons lessons_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lessons
    ADD CONSTRAINT lessons_pkey PRIMARY KEY (id);


--
-- TOC entry 4870 (class 2606 OID 17196)
-- Name: submissions_archive submissions_archive_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.submissions_archive
    ADD CONSTRAINT submissions_archive_pkey PRIMARY KEY (id);


--
-- TOC entry 4864 (class 2606 OID 17143)
-- Name: submissions submissions_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.submissions
    ADD CONSTRAINT submissions_pkey PRIMARY KEY (id);


--
-- TOC entry 4860 (class 2606 OID 17095)
-- Name: attendance unique_attendance; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT unique_attendance UNIQUE (lesson_id, student_id);


--
-- TOC entry 4854 (class 2606 OID 17055)
-- Name: group_students unique_group_student; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_students
    ADD CONSTRAINT unique_group_student UNIQUE (group_id, student_id);


--
-- TOC entry 4866 (class 2606 OID 17145)
-- Name: submissions unique_submission; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.submissions
    ADD CONSTRAINT unique_submission UNIQUE (assignment_id, student_id);


--
-- TOC entry 4840 (class 2606 OID 17231)
-- Name: users users_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);


--
-- TOC entry 4842 (class 2606 OID 16990)
-- Name: users users_login_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_login_key UNIQUE (login);


--
-- TOC entry 4844 (class 2606 OID 16988)
-- Name: users users_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);


--
-- TOC entry 4886 (class 2620 OID 17215)
-- Name: submissions trg_audit_submissions; Type: TRIGGER; Schema: public; Owner: postgres
--

CREATE TRIGGER trg_audit_submissions AFTER INSERT OR DELETE OR UPDATE ON public.submissions FOR EACH ROW EXECUTE FUNCTION public.fn_log_submission_changes();


--
-- TOC entry 4884 (class 2606 OID 17179)
-- Name: appeals appeals_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.appeals
    ADD CONSTRAINT appeals_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4885 (class 2606 OID 17174)
-- Name: appeals appeals_submission_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.appeals
    ADD CONSTRAINT appeals_submission_id_fkey FOREIGN KEY (submission_id) REFERENCES public.submissions(id) ON DELETE CASCADE;


--
-- TOC entry 4881 (class 2606 OID 17119)
-- Name: assignments assignments_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.assignments
    ADD CONSTRAINT assignments_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- TOC entry 4879 (class 2606 OID 17096)
-- Name: attendance attendance_lesson_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT attendance_lesson_id_fkey FOREIGN KEY (lesson_id) REFERENCES public.lessons(id) ON DELETE CASCADE;


--
-- TOC entry 4880 (class 2606 OID 17101)
-- Name: attendance attendance_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.attendance
    ADD CONSTRAINT attendance_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4873 (class 2606 OID 17018)
-- Name: course_resources course_resources_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.course_resources
    ADD CONSTRAINT course_resources_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- TOC entry 4876 (class 2606 OID 17056)
-- Name: group_students group_students_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_students
    ADD CONSTRAINT group_students_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- TOC entry 4877 (class 2606 OID 17061)
-- Name: group_students group_students_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.group_students
    ADD CONSTRAINT group_students_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 4874 (class 2606 OID 17034)
-- Name: groups groups_course_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.groups
    ADD CONSTRAINT groups_course_id_fkey FOREIGN KEY (course_id) REFERENCES public.courses(id) ON DELETE CASCADE;


--
-- TOC entry 4875 (class 2606 OID 17039)
-- Name: groups groups_teacher_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.groups
    ADD CONSTRAINT groups_teacher_id_fkey FOREIGN KEY (teacher_id) REFERENCES public.users(id);


--
-- TOC entry 4878 (class 2606 OID 17077)
-- Name: lessons lessons_group_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lessons
    ADD CONSTRAINT lessons_group_id_fkey FOREIGN KEY (group_id) REFERENCES public.groups(id) ON DELETE CASCADE;


--
-- TOC entry 4882 (class 2606 OID 17146)
-- Name: submissions submissions_assignment_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.submissions
    ADD CONSTRAINT submissions_assignment_id_fkey FOREIGN KEY (assignment_id) REFERENCES public.assignments(id) ON DELETE CASCADE;


--
-- TOC entry 4883 (class 2606 OID 17151)
-- Name: submissions submissions_student_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.submissions
    ADD CONSTRAINT submissions_student_id_fkey FOREIGN KEY (student_id) REFERENCES public.users(id) ON DELETE CASCADE;


--
-- TOC entry 5037 (class 0 OID 17157)
-- Dependencies: 238
-- Name: appeals; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.appeals ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5035 (class 0 OID 17083)
-- Dependencies: 232
-- Name: attendance; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.attendance ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5043 (class 3256 OID 17224)
-- Name: appeals student_appeals; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY student_appeals ON public.appeals TO student_role USING ((student_id = (NULLIF(current_setting('app.current_user_id'::text, true), ''::text))::integer)) WITH CHECK ((student_id = (NULLIF(current_setting('app.current_user_id'::text, true), ''::text))::integer));


--
-- TOC entry 5042 (class 3256 OID 17223)
-- Name: attendance student_attendance; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY student_attendance ON public.attendance FOR SELECT TO student_role USING ((student_id = (NULLIF(current_setting('app.current_user_id'::text, true), ''::text))::integer));


--
-- TOC entry 5041 (class 3256 OID 17222)
-- Name: submissions student_submissions; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY student_submissions ON public.submissions TO student_role USING ((student_id = (NULLIF(current_setting('app.current_user_id'::text, true), ''::text))::integer)) WITH CHECK ((student_id = (NULLIF(current_setting('app.current_user_id'::text, true), ''::text))::integer));


--
-- TOC entry 5036 (class 0 OID 17126)
-- Dependencies: 236
-- Name: submissions; Type: ROW SECURITY; Schema: public; Owner: postgres
--

ALTER TABLE public.submissions ENABLE ROW LEVEL SECURITY;

--
-- TOC entry 5040 (class 3256 OID 17221)
-- Name: appeals teacher_appeals; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY teacher_appeals ON public.appeals TO teacher_role USING (true);


--
-- TOC entry 5039 (class 3256 OID 17220)
-- Name: attendance teacher_attendance; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY teacher_attendance ON public.attendance TO teacher_role USING (true);


--
-- TOC entry 5038 (class 3256 OID 17219)
-- Name: submissions teacher_submissions; Type: POLICY; Schema: public; Owner: postgres
--

CREATE POLICY teacher_submissions ON public.submissions TO teacher_role USING (true);


--
-- TOC entry 5049 (class 0 OID 0)
-- Dependencies: 238
-- Name: TABLE appeals; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.appeals TO teacher_role;
GRANT SELECT,INSERT,UPDATE ON TABLE public.appeals TO student_role;


--
-- TOC entry 5051 (class 0 OID 0)
-- Dependencies: 237
-- Name: SEQUENCE appeals_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.appeals_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.appeals_id_seq TO teacher_role;
GRANT SELECT,USAGE ON SEQUENCE public.appeals_id_seq TO student_role;


--
-- TOC entry 5052 (class 0 OID 0)
-- Dependencies: 234
-- Name: TABLE assignments; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.assignments TO admin_role;
GRANT SELECT ON TABLE public.assignments TO teacher_role;
GRANT SELECT ON TABLE public.assignments TO student_role;


--
-- TOC entry 5054 (class 0 OID 0)
-- Dependencies: 233
-- Name: SEQUENCE assignments_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.assignments_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.assignments_id_seq TO teacher_role;


--
-- TOC entry 5055 (class 0 OID 0)
-- Dependencies: 232
-- Name: TABLE attendance; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.attendance TO teacher_role;
GRANT SELECT ON TABLE public.attendance TO student_role;


--
-- TOC entry 5057 (class 0 OID 0)
-- Dependencies: 231
-- Name: SEQUENCE attendance_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.attendance_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.attendance_id_seq TO teacher_role;


--
-- TOC entry 5058 (class 0 OID 0)
-- Dependencies: 241
-- Name: TABLE audit_log; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.audit_log TO admin_role;


--
-- TOC entry 5060 (class 0 OID 0)
-- Dependencies: 240
-- Name: SEQUENCE audit_log_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.audit_log_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.audit_log_id_seq TO teacher_role;


--
-- TOC entry 5061 (class 0 OID 0)
-- Dependencies: 224
-- Name: TABLE course_resources; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.course_resources TO admin_role;
GRANT SELECT ON TABLE public.course_resources TO teacher_role;
GRANT SELECT ON TABLE public.course_resources TO student_role;


--
-- TOC entry 5063 (class 0 OID 0)
-- Dependencies: 223
-- Name: SEQUENCE course_resources_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.course_resources_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.course_resources_id_seq TO teacher_role;


--
-- TOC entry 5064 (class 0 OID 0)
-- Dependencies: 222
-- Name: TABLE courses; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.courses TO admin_role;
GRANT SELECT ON TABLE public.courses TO teacher_role;
GRANT SELECT ON TABLE public.courses TO student_role;


--
-- TOC entry 5066 (class 0 OID 0)
-- Dependencies: 221
-- Name: SEQUENCE courses_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.courses_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.courses_id_seq TO teacher_role;


--
-- TOC entry 5067 (class 0 OID 0)
-- Dependencies: 228
-- Name: TABLE group_students; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.group_students TO admin_role;
GRANT SELECT ON TABLE public.group_students TO teacher_role;
GRANT SELECT ON TABLE public.group_students TO student_role;


--
-- TOC entry 5069 (class 0 OID 0)
-- Dependencies: 227
-- Name: SEQUENCE group_students_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.group_students_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.group_students_id_seq TO teacher_role;


--
-- TOC entry 5070 (class 0 OID 0)
-- Dependencies: 226
-- Name: TABLE groups; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.groups TO admin_role;
GRANT SELECT ON TABLE public.groups TO teacher_role;
GRANT SELECT ON TABLE public.groups TO student_role;


--
-- TOC entry 5072 (class 0 OID 0)
-- Dependencies: 225
-- Name: SEQUENCE groups_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.groups_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.groups_id_seq TO teacher_role;


--
-- TOC entry 5073 (class 0 OID 0)
-- Dependencies: 230
-- Name: TABLE lessons; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.lessons TO admin_role;
GRANT SELECT ON TABLE public.lessons TO teacher_role;
GRANT SELECT ON TABLE public.lessons TO student_role;


--
-- TOC entry 5075 (class 0 OID 0)
-- Dependencies: 229
-- Name: SEQUENCE lessons_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.lessons_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.lessons_id_seq TO teacher_role;


--
-- TOC entry 5076 (class 0 OID 0)
-- Dependencies: 236
-- Name: TABLE submissions; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,UPDATE ON TABLE public.submissions TO teacher_role;
GRANT SELECT,INSERT,UPDATE ON TABLE public.submissions TO student_role;


--
-- TOC entry 5077 (class 0 OID 0)
-- Dependencies: 220
-- Name: TABLE users; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE public.users TO admin_role;
GRANT SELECT ON TABLE public.users TO teacher_role;
GRANT SELECT ON TABLE public.users TO student_role;


--
-- TOC entry 5078 (class 0 OID 0)
-- Dependencies: 239
-- Name: TABLE submissions_archive; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT ON TABLE public.submissions_archive TO admin_role;


--
-- TOC entry 5080 (class 0 OID 0)
-- Dependencies: 235
-- Name: SEQUENCE submissions_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.submissions_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.submissions_id_seq TO teacher_role;
GRANT SELECT,USAGE ON SEQUENCE public.submissions_id_seq TO student_role;


--
-- TOC entry 5082 (class 0 OID 0)
-- Dependencies: 219
-- Name: SEQUENCE users_id_seq; Type: ACL; Schema: public; Owner: postgres
--

GRANT SELECT,USAGE ON SEQUENCE public.users_id_seq TO admin_role;
GRANT SELECT,USAGE ON SEQUENCE public.users_id_seq TO teacher_role;


-- Completed on 2026-12-28 17:50:59

--
-- PostgreSQL database dump complete
--

\unrestrict EXeFUJBuWbpVtykUIyqjCwCDhlBHgpKoAplsZlbBjz9ozoiih5eHVLAUwZHs0v4

