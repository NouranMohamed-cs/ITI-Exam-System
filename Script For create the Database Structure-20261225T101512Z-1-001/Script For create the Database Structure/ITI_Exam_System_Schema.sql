/* =====================================================================
   ITI Online Examination System - Database Schema (v5 - Hosting Ready)
   Ready for: db88898.databaseasp.net (MSSQL) & Local SQL Server
   Includes:
     - Full v5 Schema (16 Tables + Filtered Unique Index)
     - 2 Views: dbo.vw_Exam_Points, dbo.vw_EligibleQuestion
     - All 15 v5 Triggers (Error codes 51001..51017)
     - 2 User-Defined Table Types: dbo.tt_BranchTrack, dbo.tt_Answer
     - No CREATE DATABASE / No USE (compatible with databaseasp.net Import)
   ===================================================================== */
   


    CREATE DATABASE ITI_Exam_System;
GO
USE ITI_Exam_System;
GO


SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET NUMERIC_ROUNDABORT OFF;
GO

/* =====================================================================
   0) CLEANUP (Safe reset if re-importing on db88898)
   ===================================================================== */
DROP VIEW  IF EXISTS dbo.vw_EligibleQuestion;
DROP VIEW  IF EXISTS dbo.vw_Exam_Points;
DROP TABLE IF EXISTS dbo.Student_Answer;
DROP TABLE IF EXISTS dbo.Student_Exam;
DROP TABLE IF EXISTS dbo.Exam_Branch_Track;
DROP TABLE IF EXISTS dbo.Exam_Question;
DROP TABLE IF EXISTS dbo.Exam;
DROP TABLE IF EXISTS dbo.Choice;
DROP TABLE IF EXISTS dbo.Question;
DROP TABLE IF EXISTS dbo.Instructor_Course;
DROP TABLE IF EXISTS dbo.Instructor;
DROP TABLE IF EXISTS dbo.Student;
DROP TABLE IF EXISTS dbo.Track_Course;
DROP TABLE IF EXISTS dbo.Branch_Track;
DROP TABLE IF EXISTS dbo.Topic;
DROP TABLE IF EXISTS dbo.Course;
DROP TABLE IF EXISTS dbo.Track;
DROP TABLE IF EXISTS dbo.Branch;
GO

/* =====================================================================
   1) TABLES
   ===================================================================== */

CREATE TABLE dbo.Branch (
    BranchID    INT IDENTITY(1,1)  NOT NULL,
    Name        NVARCHAR(100)      NOT NULL,
    Location    NVARCHAR(200)      NOT NULL,
    Phone       VARCHAR(20)        NULL,

    CONSTRAINT PK_Branch      PRIMARY KEY (BranchID),
    CONSTRAINT UQ_Branch_Name UNIQUE (Name)
);

CREATE TABLE dbo.Track (
    TrackID           INT IDENTITY(1,1)  NOT NULL,
    TrackName         NVARCHAR(100)      NOT NULL,
    TrackDescription  NVARCHAR(500)      NULL,

    CONSTRAINT PK_Track      PRIMARY KEY (TrackID),
    CONSTRAINT UQ_Track_Name UNIQUE (TrackName)
);

CREATE TABLE dbo.Course (
    CourseID  INT IDENTITY(1,1)  NOT NULL,
    Name      NVARCHAR(100)      NOT NULL,
    Points    INT                NOT NULL,
    Hours     INT                NOT NULL,

    CONSTRAINT PK_Course        PRIMARY KEY (CourseID),
    CONSTRAINT UQ_Course_Name   UNIQUE (Name),
    CONSTRAINT CK_Course_Points CHECK (Points > 0),
    CONSTRAINT CK_Course_Hours  CHECK (Hours  > 0)
);

CREATE TABLE dbo.Topic (                          -- absorbs HAS TOPICS (1:M total)
    TopicID   INT IDENTITY(1,1)  NOT NULL,
    Name      NVARCHAR(150)      NOT NULL,
    CourseID  INT                NOT NULL,

    CONSTRAINT PK_Topic             PRIMARY KEY (TopicID),
    CONSTRAINT UQ_Topic_Course_Name UNIQUE (CourseID, Name),
    CONSTRAINT FK_Topic_Course      FOREIGN KEY (CourseID) REFERENCES dbo.Course(CourseID)
);

CREATE TABLE dbo.Branch_Track (                   -- from OFFERS (M:N)
    BranchID  INT  NOT NULL,
    TrackID   INT  NOT NULL,

    CONSTRAINT PK_Branch_Track        PRIMARY KEY (BranchID, TrackID),
    CONSTRAINT FK_BranchTrack_Branch  FOREIGN KEY (BranchID) REFERENCES dbo.Branch(BranchID),
    CONSTRAINT FK_BranchTrack_Track   FOREIGN KEY (TrackID)  REFERENCES dbo.Track(TrackID)
);

CREATE TABLE dbo.Track_Course (                   -- from INCLUDES (M:N)
    TrackID   INT  NOT NULL,
    CourseID  INT  NOT NULL,

    CONSTRAINT PK_Track_Course        PRIMARY KEY (TrackID, CourseID),
    CONSTRAINT FK_TrackCourse_Track   FOREIGN KEY (TrackID)  REFERENCES dbo.Track(TrackID),
    CONSTRAINT FK_TrackCourse_Course  FOREIGN KEY (CourseID) REFERENCES dbo.Course(CourseID)
);

CREATE TABLE dbo.Student (                        -- absorbs BELONGS TO (1:M total)
    StudentID     INT IDENTITY(1,1)  NOT NULL,
    FirstName     NVARCHAR(50)       NOT NULL,
    LastName      NVARCHAR(50)       NOT NULL,
    Email         NVARCHAR(150)      NOT NULL,
    PasswordHash  VARCHAR(255)       NOT NULL,
    Gender        CHAR(1)            NOT NULL,
    Phone         VARCHAR(20)        NULL,
    University    NVARCHAR(150)      NULL,
    Faculty       NVARCHAR(150)      NULL,
    Address       NVARCHAR(250)      NULL,
    GPA           DECIMAL(3,2)       NULL,
    Status        NVARCHAR(20)       NOT NULL  CONSTRAINT DF_Student_Status DEFAULT 'Active',
    BranchID      INT                NOT NULL,
    TrackID       INT                NOT NULL,

    CONSTRAINT PK_Student                  PRIMARY KEY (StudentID),
    CONSTRAINT UQ_Student_Email            UNIQUE (Email),
    CONSTRAINT UQ_Student_ID_Branch_Track  UNIQUE (StudentID, BranchID, TrackID),
    CONSTRAINT FK_Student_BranchTrack      FOREIGN KEY (BranchID, TrackID)
                                           REFERENCES dbo.Branch_Track(BranchID, TrackID),
    CONSTRAINT CK_Student_Gender           CHECK (Gender IN ('M','F')),
    CONSTRAINT CK_Student_Email            CHECK (Email LIKE '_%@_%._%'),
    CONSTRAINT CK_Student_GPA              CHECK (GPA IS NULL OR GPA BETWEEN 0 AND 4),
    CONSTRAINT CK_Student_Status           CHECK (Status IN ('Active','Graduated','Withdrawn'))
);

CREATE TABLE dbo.Instructor (                     -- absorbs WORKS IN (1:M partial)
    InstructorID  INT IDENTITY(1,1)  NOT NULL,
    FirstName     NVARCHAR(50)       NOT NULL,
    LastName      NVARCHAR(50)       NOT NULL,
    Email         NVARCHAR(150)      NOT NULL,
    Gender        CHAR(1)            NOT NULL,
    Phone         VARCHAR(20)        NULL,
    PasswordHash  VARCHAR(255)       NOT NULL,
    BranchID      INT                NULL,
    TrackID       INT                NULL,

    CONSTRAINT PK_Instructor                  PRIMARY KEY (InstructorID),
    CONSTRAINT UQ_Instructor_Email            UNIQUE (Email),
    CONSTRAINT UQ_Instructor_ID_Branch_Track  UNIQUE (InstructorID, BranchID, TrackID),
    CONSTRAINT FK_Instructor_BranchTrack      FOREIGN KEY (BranchID, TrackID)
                                              REFERENCES dbo.Branch_Track(BranchID, TrackID),
    CONSTRAINT CK_Instructor_Gender           CHECK (Gender IN ('M','F')),
    CONSTRAINT CK_Instructor_Email            CHECK (Email LIKE '_%@_%._%'),
    CONSTRAINT CK_Instructor_Branch_Track     CHECK ( (BranchID IS NULL AND TrackID IS NULL)
                                                   OR (BranchID IS NOT NULL AND TrackID IS NOT NULL) )
);

CREATE TABLE dbo.Instructor_Course (              -- from TEACH (1:M:M)
    BranchID      INT  NOT NULL,
    TrackID       INT  NOT NULL,
    CourseID      INT  NOT NULL,
    InstructorID  INT  NOT NULL,

    CONSTRAINT PK_Instructor_Course        PRIMARY KEY (BranchID, TrackID, CourseID),
    CONSTRAINT UQ_Instructor_Course        UNIQUE (InstructorID, CourseID),
    CONSTRAINT FK_InstrCourse_BranchTrack  FOREIGN KEY (BranchID, TrackID)
                                           REFERENCES dbo.Branch_Track(BranchID, TrackID),
    CONSTRAINT FK_InstrCourse_TrackCourse  FOREIGN KEY (TrackID, CourseID)
                                           REFERENCES dbo.Track_Course(TrackID, CourseID),
    CONSTRAINT FK_InstrCourse_Instructor   FOREIGN KEY (InstructorID, BranchID, TrackID)
                                           REFERENCES dbo.Instructor(InstructorID, BranchID, TrackID)
);

CREATE TABLE dbo.Question (                       -- absorbs HAS QUESTIONS (1:M total)
    QuestionID    INT IDENTITY(1,1)  NOT NULL,
    QuestionText  NVARCHAR(1000)     NOT NULL,
    QuestionType  NVARCHAR(20)       NOT NULL,
    Points        INT                NOT NULL,
    CourseID      INT                NOT NULL,

    CONSTRAINT PK_Question            PRIMARY KEY (QuestionID),
    CONSTRAINT UQ_Question_ID_Course  UNIQUE (QuestionID, CourseID),
    CONSTRAINT FK_Question_Course     FOREIGN KEY (CourseID) REFERENCES dbo.Course(CourseID),
    CONSTRAINT CK_Question_Type       CHECK (QuestionType IN ('MCQ','TrueFalse')),
    CONSTRAINT CK_Question_Points     CHECK (Points > 0)
);

CREATE TABLE dbo.Choice (                         -- weak entity of Question
    QuestionID  INT            NOT NULL,
    ChoiceNo    INT            NOT NULL,
    ChoiceText  NVARCHAR(500)  NOT NULL,
    IsCorrect   BIT            NOT NULL  CONSTRAINT DF_Choice_IsCorrect DEFAULT 0,

    CONSTRAINT PK_Choice           PRIMARY KEY (QuestionID, ChoiceNo),
    CONSTRAINT FK_Choice_Question  FOREIGN KEY (QuestionID) REFERENCES dbo.Question(QuestionID)
                                   ON DELETE CASCADE,
    CONSTRAINT CK_Choice_No        CHECK (ChoiceNo > 0)
);
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- Filtered Unique Index: one correct choice per question
CREATE UNIQUE INDEX UX_Choice_OneCorrectPerQuestion
    ON dbo.Choice(QuestionID) WHERE IsCorrect = 1;
GO

CREATE TABLE dbo.Exam (                           -- absorbs HAS EXAMS + GENERATES
    ExamID        INT IDENTITY(1,1)  NOT NULL,
    Start_Date    DATETIME2(0)       NOT NULL,
    End_Date      DATETIME2(0)       NOT NULL,
    Duration      INT                NOT NULL,
    ExamType      NVARCHAR(20)       NOT NULL  CONSTRAINT DF_Exam_Type DEFAULT 'Normal',
    CourseID      INT                NOT NULL,
    InstructorID  INT                NOT NULL,

    CONSTRAINT PK_Exam                  PRIMARY KEY (ExamID),
    CONSTRAINT UQ_Exam_ID_Course        UNIQUE (ExamID, CourseID),
    CONSTRAINT FK_Exam_Course           FOREIGN KEY (CourseID) REFERENCES dbo.Course(CourseID),
    CONSTRAINT FK_Exam_InstructorCourse FOREIGN KEY (InstructorID, CourseID)
                                        REFERENCES dbo.Instructor_Course(InstructorID, CourseID),
    CONSTRAINT CK_Exam_Dates            CHECK (End_Date > Start_Date),
    CONSTRAINT CK_Exam_Duration         CHECK (Duration > 0
                                           AND Duration <= DATEDIFF(MINUTE, Start_Date, End_Date)),
    CONSTRAINT CK_Exam_Type             CHECK (ExamType IN ('Normal','Corrective'))
);

CREATE TABLE dbo.Exam_Question (                  -- from CONTAINS (M:N)
    ExamID      INT  NOT NULL,
    QuestionID  INT  NOT NULL,
    CourseID    INT  NOT NULL,
    QuestionNo  INT  NOT NULL,

    CONSTRAINT PK_Exam_Question          PRIMARY KEY (ExamID, QuestionID),
    CONSTRAINT UQ_Exam_QuestionNo        UNIQUE (ExamID, QuestionNo),
    CONSTRAINT FK_ExamQuestion_Exam      FOREIGN KEY (ExamID, CourseID)
                                         REFERENCES dbo.Exam(ExamID, CourseID),
    CONSTRAINT FK_ExamQuestion_Question  FOREIGN KEY (QuestionID, CourseID)
                                         REFERENCES dbo.Question(QuestionID, CourseID),
    CONSTRAINT CK_ExamQuestion_No        CHECK (QuestionNo > 0)
);

CREATE TABLE dbo.Exam_Branch_Track (              -- from ASSIGNED TO (M:N)
    ExamID    INT  NOT NULL,
    BranchID  INT  NOT NULL,
    TrackID   INT  NOT NULL,

    CONSTRAINT PK_Exam_Branch_Track     PRIMARY KEY (ExamID, BranchID, TrackID),
    CONSTRAINT FK_ExamBT_Exam           FOREIGN KEY (ExamID) REFERENCES dbo.Exam(ExamID),
    CONSTRAINT FK_ExamBT_BranchTrack    FOREIGN KEY (BranchID, TrackID)
                                        REFERENCES dbo.Branch_Track(BranchID, TrackID)
);

CREATE TABLE dbo.Student_Exam (                   -- from TAKES (M:N)
    StudentID   INT           NOT NULL,
    ExamID      INT           NOT NULL,
    BranchID    INT           NOT NULL,
    TrackID     INT           NOT NULL,
    Grade       DECIMAL(6,2)  NULL,
    StartTime   DATETIME2(0)  NOT NULL  CONSTRAINT DF_StudentExam_Start DEFAULT SYSDATETIME(),
    SubmitTime  DATETIME2(0)  NULL,

    CONSTRAINT PK_Student_Exam          PRIMARY KEY (StudentID, ExamID),
    CONSTRAINT FK_StudentExam_Student   FOREIGN KEY (StudentID, BranchID, TrackID)
                                        REFERENCES dbo.Student(StudentID, BranchID, TrackID),
    CONSTRAINT FK_StudentExam_ExamBT    FOREIGN KEY (ExamID, BranchID, TrackID)
                                        REFERENCES dbo.Exam_Branch_Track(ExamID, BranchID, TrackID),
    CONSTRAINT CK_StudentExam_Grade     CHECK (Grade IS NULL OR Grade >= 0),
    CONSTRAINT CK_StudentExam_Submit    CHECK (SubmitTime IS NULL OR SubmitTime >= StartTime)
);

CREATE TABLE dbo.Student_Answer (                 -- from ANSWERS (TAKES x CONTAINS x CHOICE)
    StudentID   INT  NOT NULL,
    ExamID      INT  NOT NULL,
    QuestionID  INT  NOT NULL,
    ChoiceNo    INT  NOT NULL,

    CONSTRAINT PK_Student_Answer             PRIMARY KEY (StudentID, ExamID, QuestionID),
    CONSTRAINT FK_StudentAnswer_StudentExam  FOREIGN KEY (StudentID, ExamID)
                                             REFERENCES dbo.Student_Exam(StudentID, ExamID),
    CONSTRAINT FK_StudentAnswer_ExamQuestion FOREIGN KEY (ExamID, QuestionID)
                                             REFERENCES dbo.Exam_Question(ExamID, QuestionID),
    CONSTRAINT FK_StudentAnswer_Choice       FOREIGN KEY (QuestionID, ChoiceNo)
                                             REFERENCES dbo.Choice(QuestionID, ChoiceNo)
);
GO


/* =====================================================================
   2) VIEW: EXAM.Points = sum of its questions' points
   ===================================================================== */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER VIEW dbo.vw_Exam_Points
AS
SELECT  e.ExamID,
        e.CourseID,
        ISNULL(SUM(q.Points), 0) AS Points
FROM    dbo.Exam e
LEFT JOIN dbo.Exam_Question eq ON eq.ExamID = e.ExamID
LEFT JOIN dbo.Question      q  ON q.QuestionID = eq.QuestionID
GROUP BY e.ExamID, e.CourseID;
GO


/* =====================================================================
   3) TRIGGERS (All 15 v5 Triggers - Error codes 51001..51017)
   ===================================================================== */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* ---------- 3.1 Attempt window validation ---------- */
CREATE OR ALTER TRIGGER dbo.trg_StudentExam_Validate
ON dbo.Student_Exam
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Exam e ON e.ExamID = i.ExamID
        WHERE i.StartTime NOT BETWEEN e.Start_Date AND e.End_Date
           OR i.SubmitTime > e.End_Date
           OR i.SubmitTime > DATEADD(MINUTE, e.Duration, i.StartTime)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51001, 'Invalid attempt: StartTime must be inside the exam window and SubmitTime must not exceed End_Date.', 1;
    END
END;
GO

/* ---------- 3.2 [v5] Answer insert/update/delete allowed only while attempt is active ---------- */
CREATE OR ALTER TRIGGER dbo.trg_StudentAnswer_CheckAttempt
ON dbo.Student_Answer
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(TRY_CONVERT(INT, SESSION_CONTEXT(N'AllowAttemptDelete')), 0) = 1
       AND NOT EXISTS (SELECT 1 FROM inserted)
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM (SELECT StudentID, ExamID FROM inserted
              UNION
              SELECT StudentID, ExamID FROM deleted) a
        JOIN dbo.Student_Exam se ON se.StudentID = a.StudentID AND se.ExamID = a.ExamID
        JOIN dbo.Exam e          ON e.ExamID = a.ExamID
        WHERE se.SubmitTime IS NOT NULL
           OR SYSDATETIME() > e.End_Date
           OR SYSDATETIME() > DATEADD(MINUTE, e.Duration, se.StartTime)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51002, 'Answer change rejected: exam already submitted or time is over.', 1;
    END
END;
GO

/* ---------- 3.3 Auto-calculate Grade on SubmitTime update ---------- */
CREATE OR ALTER TRIGGER dbo.trg_StudentExam_CalcGrade
ON dbo.Student_Exam
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT UPDATE(SubmitTime) RETURN;

    EXEC sys.sp_set_session_context @key = N'AllowGradeCalculation', @value = 1;

    BEGIN TRY
        UPDATE se
        SET Grade = ISNULL((
                SELECT SUM(q.Points)
                FROM dbo.Student_Answer sa
                JOIN dbo.Choice   c ON c.QuestionID = sa.QuestionID
                                   AND c.ChoiceNo   = sa.ChoiceNo
                                   AND c.IsCorrect  = 1
                JOIN dbo.Question q ON q.QuestionID = sa.QuestionID
                WHERE sa.StudentID = se.StudentID
                  AND sa.ExamID    = se.ExamID
            ), 0)
        FROM dbo.Student_Exam se
        JOIN inserted i ON i.StudentID = se.StudentID AND i.ExamID = se.ExamID
        WHERE i.SubmitTime IS NOT NULL;

        EXEC sys.sp_set_session_context @key = N'AllowGradeCalculation', @value = NULL;
    END TRY
    BEGIN CATCH
        EXEC sys.sp_set_session_context @key = N'AllowGradeCalculation', @value = NULL;
        THROW;
    END CATCH;
END;
GO

/* ---------- 3.4 [v5] Prevent manual Grade insert or update ---------- */
CREATE OR ALTER TRIGGER dbo.trg_StudentExam_ProtectGrade
ON dbo.Student_Exam
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(TRY_CONVERT(INT, SESSION_CONTEXT(N'AllowGradeCalculation')), 0) <> 1
       AND EXISTS (
            SELECT 1
            FROM inserted i
            LEFT JOIN deleted d
              ON d.StudentID = i.StudentID
             AND d.ExamID = i.ExamID
            WHERE (d.StudentID IS NULL AND i.Grade IS NOT NULL)
               OR (d.StudentID IS NOT NULL AND (   i.Grade <> d.Grade
                                                OR (i.Grade IS NULL AND d.Grade IS NOT NULL)
                                                OR (i.Grade IS NOT NULL AND d.Grade IS NULL)))
       )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51007, 'Grade is calculated automatically and cannot be set or changed manually.', 1;
    END
END;
GO

/* ---------- 3.5 Lock exam questions once exam starts ---------- */
CREATE OR ALTER TRIGGER dbo.trg_ExamQuestion_LockAfterStart
ON dbo.Exam_Question
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT ExamID FROM inserted
              UNION
              SELECT ExamID FROM deleted) x
        JOIN dbo.Exam e ON e.ExamID = x.ExamID
        WHERE e.Start_Date <= SYSDATETIME()
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51003, 'Cannot change the questions of an exam that has already started.', 1;
    END
END;
GO

/* ---------- 3.6 Exam Start_Date must be in the future ---------- */
CREATE OR ALTER TRIGGER dbo.trg_Exam_FutureDate
ON dbo.Exam
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON d.ExamID = i.ExamID
        WHERE i.Start_Date <= SYSDATETIME()
          AND (d.ExamID IS NULL OR d.Start_Date <> i.Start_Date)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51004, 'Exam Start_Date must be in the future.', 1;
    END
END;
GO

/* ---------- 3.7 Validate choices when adding question to exam ---------- */
CREATE OR ALTER TRIGGER dbo.trg_ExamQuestion_OneCorrectChoice
ON dbo.Exam_Question
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Question q ON q.QuestionID = i.QuestionID
        OUTER APPLY (
            SELECT COUNT(*) AS ChoiceCount,
                   SUM(CASE WHEN c.IsCorrect = 1 THEN 1 ELSE 0 END) AS CorrectCount
            FROM dbo.Choice c
            WHERE c.QuestionID = i.QuestionID
        ) x
        WHERE ISNULL(x.CorrectCount, 0) <> 1
           OR (q.QuestionType = 'TrueFalse' AND ISNULL(x.ChoiceCount, 0) <> 2)
           OR (q.QuestionType = 'MCQ' AND ISNULL(x.ChoiceCount, 0) < 2)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51005, 'Invalid choices: each exam question needs exactly one correct choice; TrueFalse needs exactly 2 choices and MCQ needs at least 2.', 1;
    END
END;
GO

/* ---------- 3.8 [v5] Keep valid choices for questions used in exams ---------- */
CREATE OR ALTER TRIGGER dbo.trg_Choice_KeepOneCorrect
ON dbo.Choice
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT QuestionID FROM inserted
              UNION
              SELECT QuestionID FROM deleted) x
        WHERE EXISTS (SELECT 1 FROM dbo.Exam_Question eq WHERE eq.QuestionID = x.QuestionID)
          AND (
              (SELECT COUNT(*) FROM dbo.Choice c
               WHERE c.QuestionID = x.QuestionID AND c.IsCorrect = 1) <> 1
              OR EXISTS (
                  SELECT 1
                  FROM dbo.Question q
                  WHERE q.QuestionID = x.QuestionID
                    AND (
                        (q.QuestionType = 'TrueFalse'
                         AND (SELECT COUNT(*) FROM dbo.Choice c2 WHERE c2.QuestionID = x.QuestionID) <> 2)
                        OR
                        (q.QuestionType = 'MCQ'
                         AND (SELECT COUNT(*) FROM dbo.Choice c2 WHERE c2.QuestionID = x.QuestionID) < 2)
                    )
              )
          )
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51006, 'A question used in an exam must keep exactly one correct choice.', 1;
    END
END;
GO

/* ---------- 3.9 Validate QuestionType change for exam questions ---------- */
CREATE OR ALTER TRIGGER dbo.trg_Question_ValidateTypeForExam
ON dbo.Question
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(QuestionType)
       AND EXISTS (
            SELECT 1
            FROM inserted i
            JOIN dbo.Exam_Question eq ON eq.QuestionID = i.QuestionID
            WHERE (i.QuestionType = 'TrueFalse'
                   AND (SELECT COUNT(*) FROM dbo.Choice c WHERE c.QuestionID = i.QuestionID) <> 2)
               OR (i.QuestionType = 'MCQ'
                   AND (SELECT COUNT(*) FROM dbo.Choice c WHERE c.QuestionID = i.QuestionID) < 2)
       )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51008, 'QuestionType cannot be changed because the existing choices do not satisfy the selected type.', 1;
    END
END;
GO

/* ---------- 3.10 [v5] Assigned track must include the exam's course ---------- */
CREATE OR ALTER TRIGGER dbo.trg_ExamBranchTrack_CourseInTrack
ON dbo.Exam_Branch_Track
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN dbo.Exam e ON e.ExamID = i.ExamID
        WHERE NOT EXISTS (SELECT 1
                          FROM dbo.Track_Course tc
                          WHERE tc.TrackID  = i.TrackID
                            AND tc.CourseID = e.CourseID)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51009, 'The track assigned to the exam must include the exam course.', 1;
    END
END;
GO

/* ---------- 3.11 [v5] Lock question points/text/course after exam starts ---------- */
CREATE OR ALTER TRIGGER dbo.trg_Question_LockAfterExamStart
ON dbo.Question
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF (UPDATE(Points) OR UPDATE(QuestionText) OR UPDATE(CourseID))
       AND EXISTS (
            SELECT 1
            FROM inserted i
            JOIN deleted d            ON d.QuestionID = i.QuestionID
            JOIN dbo.Exam_Question eq ON eq.QuestionID = i.QuestionID
            JOIN dbo.Exam e           ON e.ExamID = eq.ExamID
            WHERE e.Start_Date <= SYSDATETIME()
              AND (i.Points <> d.Points OR i.QuestionText <> d.QuestionText OR i.CourseID <> d.CourseID)
       )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51010, 'Cannot change points, text or course of a question used in an exam that has already started.', 1;
    END
END;
GO

/* ---------- 3.12 [v5] Lock choices of questions in started exams ---------- */
CREATE OR ALTER TRIGGER dbo.trg_Choice_LockAfterExamStart
ON dbo.Choice
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT QuestionID FROM inserted
              UNION
              SELECT QuestionID FROM deleted) x
        JOIN dbo.Exam_Question eq ON eq.QuestionID = x.QuestionID
        JOIN dbo.Exam e           ON e.ExamID = eq.ExamID
        WHERE e.Start_Date <= SYSDATETIME()
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51011, 'Cannot change the choices of a question used in an exam that has already started.', 1;
    END
END;
GO

/* ---------- 3.13 [v5] Lock exam metadata once started ---------- */
CREATE OR ALTER TRIGGER dbo.trg_Exam_LockAfterStart
ON dbo.Exam
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.ExamID = i.ExamID
        WHERE d.Start_Date <= SYSDATETIME()
          AND (   i.Start_Date   <> d.Start_Date
               OR i.End_Date     <> d.End_Date
               OR i.Duration     <> d.Duration
               OR i.ExamType     <> d.ExamType
               OR i.CourseID     <> d.CourseID
               OR i.InstructorID <> d.InstructorID)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51012, 'Cannot change an exam that has already started.', 1;
    END
END;
GO

/* ---------- 3.14 [v5] Protect attempt timestamps and key columns ---------- */
CREATE OR ALTER TRIGGER dbo.trg_StudentExam_ProtectTimes
ON dbo.Student_Exam
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted i
            WHERE i.StartTime  > DATEADD(SECOND, 2, SYSDATETIME())
               OR i.SubmitTime IS NOT NULL
        )
        BEGIN
            ROLLBACK TRANSACTION;
            THROW 51016, 'A new attempt cannot start in the future and cannot be created already submitted.', 1;
        END
        RETURN;
    END

    IF (SELECT COUNT(*)
        FROM inserted i
        JOIN deleted d ON d.StudentID = i.StudentID AND d.ExamID = i.ExamID)
       <> (SELECT COUNT(*) FROM inserted)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51013, 'StudentID / ExamID / BranchID / TrackID of an attempt cannot be changed.', 1;
    END

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.StudentID = i.StudentID AND d.ExamID = i.ExamID
        WHERE i.BranchID <> d.BranchID OR i.TrackID <> d.TrackID
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51013, 'StudentID / ExamID / BranchID / TrackID of an attempt cannot be changed.', 1;
    END

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.StudentID = i.StudentID AND d.ExamID = i.ExamID
        WHERE i.StartTime <> d.StartTime
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51014, 'StartTime cannot be changed after the attempt is created.', 1;
    END

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.StudentID = i.StudentID AND d.ExamID = i.ExamID
        WHERE d.SubmitTime IS NOT NULL
          AND (i.SubmitTime IS NULL OR i.SubmitTime <> d.SubmitTime)
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51015, 'SubmitTime can be set only once and cannot be changed or cleared.', 1;
    END

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.StudentID = i.StudentID AND d.ExamID = i.ExamID
        WHERE d.SubmitTime IS NULL
          AND i.SubmitTime > DATEADD(SECOND, 2, SYSDATETIME())
    )
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51016, 'SubmitTime cannot be in the future.', 1;
    END
END;
GO

/* ---------- 3.15 [v5] Block direct deletion of exam attempts ---------- */
CREATE OR ALTER TRIGGER dbo.trg_StudentExam_ProtectDelete
ON dbo.Student_Exam
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF ISNULL(TRY_CONVERT(INT, SESSION_CONTEXT(N'AllowAttemptDelete')), 0) <> 1
       AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 51017, 'Exam attempts cannot be deleted directly; use usp_StudentExam_Delete.', 1;
    END
END;
GO


/* =====================================================================
   4) HELPER OBJECTS FOR STORED PROCEDURES
   ===================================================================== */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER VIEW dbo.vw_EligibleQuestion
AS
SELECT q.QuestionID, q.CourseID, q.QuestionType, q.Points
FROM dbo.Question q
CROSS APPLY (
    SELECT COUNT(*)                                          AS ChoiceCount,
           SUM(CASE WHEN c.IsCorrect = 1 THEN 1 ELSE 0 END)  AS CorrectCount
    FROM dbo.Choice c
    WHERE c.QuestionID = q.QuestionID
) x
WHERE x.CorrectCount = 1
  AND ( (q.QuestionType = 'TrueFalse' AND x.ChoiceCount = 2)
     OR (q.QuestionType = 'MCQ'       AND x.ChoiceCount >= 2) );
GO

IF TYPE_ID(N'dbo.tt_BranchTrack') IS NULL
    CREATE TYPE dbo.tt_BranchTrack AS TABLE (
        BranchID  INT NOT NULL,
        TrackID   INT NOT NULL,
        PRIMARY KEY (BranchID, TrackID)
    );
GO

IF TYPE_ID(N'dbo.tt_Answer') IS NULL
    CREATE TYPE dbo.tt_Answer AS TABLE (
        QuestionID  INT NOT NULL,
        ChoiceNo    INT NOT NULL,
        PRIMARY KEY (QuestionID)
    );
GO
