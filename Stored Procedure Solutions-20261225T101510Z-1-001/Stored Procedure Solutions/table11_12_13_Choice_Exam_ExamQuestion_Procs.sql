/* =====================================================================
   ITI Online Examination System - SQL Server
   Script 02 (v3): CRUD procedures for Choice, Exam, Exam_Question (12)
   Changes vs v2 (from the audit on the live database):
     - Choice_Update : @IsCorrect INT + validation (BIT turned 2 into 1);
                       locks the Question row like Choice_Insert
     - Choice_Insert : started-exam check BEFORE the TrueFalse limit
                       (51011 now wins over 51018)
     - Choice_Delete : existence check moved inside the transaction (no
                       TOCTOU race), Question locked first
     - Exam_Insert/Update : DATEDIFF_BIG(SECOND) check (no overflow 535,
                       no 20-second window with Duration = 1),
                       ExamType trimmed and stored in canonical case,
                       instructor existence check (50001),
                       redundant date condition removed
     - Exam_Insert   : Course / Instructor checks inside the transaction
     - ExamQuestion_Update/Delete : Exam row locked first (same order as Insert)
     - SELECT procedures: no ROLLBACK in CATCH (nothing to roll back)
   Error codes: 50xxx from the plan; 51xxx = schema trigger codes.
   Note: the procedures roll back the WHOLE transaction on error (the
   schema triggers do the same), so call them outside an outer transaction.
   ===================================================================== */
USE ITI_Exam_System;
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* Error mapping used in every write-procedure CATCH block
   2627 / 2601                      -> 50003  duplicate
   547 on parent DELETE/UPDATE      -> 50002  row in use
   547 on CHECK / FK-on-insert      -> 50022  invalid input
   50xxx / 51xxx raised by us or by the schema triggers are re-thrown as is.

   "Exam started" = Start_Date <= SYSDATETIME() OR a Student_Exam row exists. */

/* =====================================================================
   CHOICE
   ===================================================================== */

-- SELECT -------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_Choice_Select
    @QuestionID INT = NULL,
    @ChoiceNo   INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.QuestionID, c.ChoiceNo, c.ChoiceText, c.IsCorrect
    FROM   dbo.Choice AS c
    WHERE  (@QuestionID IS NULL OR c.QuestionID = @QuestionID)
      AND  (@ChoiceNo   IS NULL OR c.ChoiceNo   = @ChoiceNo)
    ORDER BY c.QuestionID, c.ChoiceNo;
END
GO

-- INSERT (ChoiceNo = MAX+1, returned) --------------------------------
-- TrueFalse: at most 2 choices (friendly early check, 51018 = same code as
-- trg_Choice_TrueFalseMaxTwo, which guards every write path). MCQ: no limit.
-- The row is inserted with IsCorrect = 0, then the flag is moved with ONE
-- atomic UPDATE so trg_Choice_KeepOneCorrect (51006) never sees 0 correct.
CREATE OR ALTER PROCEDURE dbo.usp_Choice_Insert
    @QuestionID INT,
    @ChoiceText NVARCHAR(500),
    @IsCorrect  INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @QuestionID IS NULL OR @IsCorrect IS NULL OR @IsCorrect NOT IN (0, 1)
           OR @ChoiceText IS NULL OR LEN(LTRIM(RTRIM(@ChoiceText))) = 0
            THROW 50022, N'Invalid input', 1;

        DECLARE @QuestionType NVARCHAR(20), @ChoicesCount INT, @MaxNo INT, @ChoiceNo INT;

        BEGIN TRANSACTION;

        SELECT @QuestionType = QuestionType
        FROM   dbo.Question WITH (UPDLOCK, HOLDLOCK)
        WHERE  QuestionID = @QuestionID;

        IF @QuestionType IS NULL
            THROW 50001, N'Question not found', 1;

        -- question used in an exam that already started (trg_Choice_LockAfterExamStart)
        IF EXISTS (SELECT 1
                   FROM   dbo.Exam_Question eq
                   JOIN   dbo.Exam e ON e.ExamID = eq.ExamID
                   WHERE  eq.QuestionID = @QuestionID AND e.Start_Date <= SYSDATETIME())
            THROW 51011, N'The choices of a question used in a started exam cannot be changed', 1;

        SELECT @ChoicesCount = COUNT(*), @MaxNo = ISNULL(MAX(ChoiceNo), 0)
        FROM   dbo.Choice
        WHERE  QuestionID = @QuestionID;

        IF @QuestionType = N'TrueFalse' AND @ChoicesCount >= 2
            THROW 51018, N'A TrueFalse question cannot have more than 2 choices', 1;

        SET @ChoiceNo = @MaxNo + 1;

        INSERT INTO dbo.Choice (QuestionID, ChoiceNo, ChoiceText, IsCorrect)
        VALUES (@QuestionID, @ChoiceNo, @ChoiceText, 0);

        IF @IsCorrect = 1
            UPDATE dbo.Choice
            SET    IsCorrect = CASE WHEN ChoiceNo = @ChoiceNo THEN 1 ELSE 0 END
            WHERE  QuestionID = @QuestionID
              AND (ChoiceNo = @ChoiceNo OR IsCorrect = 1);

        COMMIT TRANSACTION;

        SELECT @QuestionID AS QuestionID, @ChoiceNo AS ChoiceNo;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

-- UPDATE -------------------------------------------------------------
-- Clearing the only correct choice of a question that is NOT in any exam is
-- allowed (draft); the question just drops out of vw_EligibleQuestion.
CREATE OR ALTER PROCEDURE dbo.usp_Choice_Update
    @QuestionID INT,
    @ChoiceNo   INT,
    @ChoiceText NVARCHAR(500),
    @IsCorrect  INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @QuestionID IS NULL OR @ChoiceNo IS NULL
           OR @IsCorrect IS NULL OR @IsCorrect NOT IN (0, 1)
           OR @ChoiceText IS NULL OR LEN(LTRIM(RTRIM(@ChoiceText))) = 0
            THROW 50022, N'Invalid input', 1;

        DECLARE @QuestionType NVARCHAR(20);

        BEGIN TRANSACTION;

        -- same lock order as Insert / Delete: Question first, then Choice
        SELECT @QuestionType = QuestionType
        FROM   dbo.Question WITH (UPDLOCK, HOLDLOCK)
        WHERE  QuestionID = @QuestionID;

        IF @QuestionType IS NULL
            THROW 50001, N'Row not found', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Choice WITH (UPDLOCK, HOLDLOCK)
                       WHERE QuestionID = @QuestionID AND ChoiceNo = @ChoiceNo)
            THROW 50001, N'Row not found', 1;

        IF @IsCorrect = 1
            -- one statement: new correct choice = 1, old correct choice = 0
            UPDATE dbo.Choice
            SET    ChoiceText = CASE WHEN ChoiceNo = @ChoiceNo THEN @ChoiceText ELSE ChoiceText END,
                   IsCorrect  = CASE WHEN ChoiceNo = @ChoiceNo THEN 1 ELSE 0 END
            WHERE  QuestionID = @QuestionID
              AND (ChoiceNo = @ChoiceNo OR IsCorrect = 1);
        ELSE
            UPDATE dbo.Choice
            SET    ChoiceText = @ChoiceText,
                   IsCorrect  = 0
            WHERE  QuestionID = @QuestionID AND ChoiceNo = @ChoiceNo;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

-- DELETE -------------------------------------------------------------
-- 50002 if a student answer points to it (FK_StudentAnswer_Choice).
-- Triggers 51006 / 51011 protect questions used in exams.
CREATE OR ALTER PROCEDURE dbo.usp_Choice_Delete
    @QuestionID INT,
    @ChoiceNo   INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @QuestionID IS NULL OR @ChoiceNo IS NULL
            THROW 50022, N'Invalid input', 1;

        DECLARE @QuestionType NVARCHAR(20);

        BEGIN TRANSACTION;

        SELECT @QuestionType = QuestionType
        FROM   dbo.Question WITH (UPDLOCK, HOLDLOCK)
        WHERE  QuestionID = @QuestionID;

        IF @QuestionType IS NULL
            THROW 50001, N'Row not found', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Choice WITH (UPDLOCK, HOLDLOCK)
                       WHERE QuestionID = @QuestionID AND ChoiceNo = @ChoiceNo)
            THROW 50001, N'Row not found', 1;

        DELETE FROM dbo.Choice WHERE QuestionID = @QuestionID AND ChoiceNo = @ChoiceNo;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

/* =====================================================================
   EXAM   (Points is derived: returned as TotalPoints from vw_Exam_Points)
   ===================================================================== */

-- SELECT -------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_Exam_Select
    @ExamID       INT = NULL,
    @CourseID     INT = NULL,
    @InstructorID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT e.ExamID, e.Start_Date, e.End_Date, e.Duration, e.ExamType,
           e.CourseID, e.InstructorID,
           p.Points AS TotalPoints
    FROM   dbo.Exam AS e
    JOIN   dbo.vw_Exam_Points AS p ON p.ExamID = e.ExamID
    WHERE  (@ExamID       IS NULL OR e.ExamID       = @ExamID)
      AND  (@CourseID     IS NULL OR e.CourseID     = @CourseID)
      AND  (@InstructorID IS NULL OR e.InstructorID = @InstructorID)
    ORDER BY e.ExamID;
END
GO

-- INSERT (returns ExamID) --------------------------------------------
-- Admin path. Normal creation goes through usp_Exam_Generate.
CREATE OR ALTER PROCEDURE dbo.usp_Exam_Insert
    @Start_Date   DATETIME2(0),
    @End_Date     DATETIME2(0),
    @Duration     INT,
    @ExamType     NVARCHAR(20),
    @CourseID     INT,
    @InstructorID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        -- canonical ExamType: trim, case-insensitive match, store exact spelling
        SET @ExamType = CASE LTRIM(RTRIM(@ExamType))
                            WHEN N'Normal'     THEN N'Normal'
                            WHEN N'Corrective' THEN N'Corrective'
                            ELSE NULL END;

        IF @Start_Date IS NULL OR @End_Date IS NULL OR @End_Date <= @Start_Date
           OR @Duration IS NULL OR @Duration <= 0
           OR @ExamType IS NULL OR @CourseID IS NULL OR @InstructorID IS NULL
            THROW 50022, N'Invalid input: check the dates, duration and exam type', 1;

        -- window must fit the schema check CK_Exam_Duration (DATEDIFF in INT minutes)
        -- and must be at least Duration minutes long, counted in real seconds
        IF DATEDIFF_BIG(MINUTE, @Start_Date, @End_Date) > 2147483647
           OR CAST(@Duration AS BIGINT) * 60 > DATEDIFF_BIG(SECOND, @Start_Date, @End_Date)
            THROW 50022, N'Invalid input: the duration is longer than the exam window, or the window is too large', 1;

        IF @Start_Date <= SYSDATETIME()                              -- trg_Exam_FutureDate
            THROW 50022, N'Invalid input: the exam start date must be in the future', 1;

        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dbo.Course WITH (HOLDLOCK) WHERE CourseID = @CourseID)
            THROW 50001, N'Course not found', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Instructor WITH (HOLDLOCK) WHERE InstructorID = @InstructorID)
            THROW 50001, N'Instructor not found', 1;

        -- Rule R2: the instructor must teach the course
        IF NOT EXISTS (SELECT 1 FROM dbo.Instructor_Course WITH (HOLDLOCK)
                       WHERE InstructorID = @InstructorID AND CourseID = @CourseID)
            THROW 50020, N'The instructor does not teach this course (rule R2)', 1;

        INSERT INTO dbo.Exam (Start_Date, End_Date, Duration, ExamType, CourseID, InstructorID)
        VALUES (@Start_Date, @End_Date, @Duration, @ExamType, @CourseID, @InstructorID);

        DECLARE @NewID INT = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SELECT @NewID AS ExamID;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

-- UPDATE (CourseID / InstructorID are not changeable) -----------------
CREATE OR ALTER PROCEDURE dbo.usp_Exam_Update
    @ExamID     INT,
    @Start_Date DATETIME2(0),
    @End_Date   DATETIME2(0),
    @Duration   INT,
    @ExamType   NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        SET @ExamType = CASE LTRIM(RTRIM(@ExamType))
                            WHEN N'Normal'     THEN N'Normal'
                            WHEN N'Corrective' THEN N'Corrective'
                            ELSE NULL END;

        IF @ExamID IS NULL OR @Start_Date IS NULL OR @End_Date IS NULL OR @End_Date <= @Start_Date
           OR @Duration IS NULL OR @Duration <= 0 OR @ExamType IS NULL
            THROW 50022, N'Invalid input: check the dates, duration and exam type', 1;

        IF DATEDIFF_BIG(MINUTE, @Start_Date, @End_Date) > 2147483647
           OR CAST(@Duration AS BIGINT) * 60 > DATEDIFF_BIG(SECOND, @Start_Date, @End_Date)
            THROW 50022, N'Invalid input: the duration is longer than the exam window, or the window is too large', 1;

        DECLARE @OldStart DATETIME2(0);

        BEGIN TRANSACTION;

        SELECT @OldStart = Start_Date
        FROM   dbo.Exam WITH (UPDLOCK, HOLDLOCK)
        WHERE  ExamID = @ExamID;

        IF @OldStart IS NULL
            THROW 50001, N'Row not found', 1;

        IF @OldStart <= SYSDATETIME()
           OR EXISTS (SELECT 1 FROM dbo.Student_Exam WHERE ExamID = @ExamID)
            THROW 50002, N'Row is in use: the exam has started and cannot be changed', 1;

        -- the exam has not started, so the new start must also be in the future
        IF @Start_Date <= SYSDATETIME()
            THROW 50022, N'Invalid input: the exam start date must be in the future', 1;

        UPDATE dbo.Exam
        SET    Start_Date = @Start_Date,
               End_Date   = @End_Date,
               Duration   = @Duration,
               ExamType   = @ExamType
        WHERE  ExamID = @ExamID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

-- DELETE (also removes the exam's Exam_Question + Exam_Branch_Track) --
CREATE OR ALTER PROCEDURE dbo.usp_Exam_Delete
    @ExamID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @ExamID IS NULL
            THROW 50022, N'Invalid input', 1;

        DECLARE @Start DATETIME2(0);

        BEGIN TRANSACTION;

        SELECT @Start = Start_Date
        FROM   dbo.Exam WITH (UPDLOCK, HOLDLOCK)
        WHERE  ExamID = @ExamID;

        IF @Start IS NULL
            THROW 50001, N'Row not found', 1;

        IF @Start <= SYSDATETIME()
           OR EXISTS (SELECT 1 FROM dbo.Student_Exam WHERE ExamID = @ExamID)
            THROW 50002, N'Row is in use: the exam has started and cannot be deleted', 1;

        DELETE FROM dbo.Exam_Question     WHERE ExamID = @ExamID;
        DELETE FROM dbo.Exam_Branch_Track WHERE ExamID = @ExamID;
        DELETE FROM dbo.Exam              WHERE ExamID = @ExamID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

/* =====================================================================
   EXAM_QUESTION
   CourseID is read from Exam and must equal the question's course (R1).
   Choice validity (exactly one correct, TrueFalse = 2, MCQ >= 2) is
   enforced by trg_ExamQuestion_OneCorrectChoice (51005).
   Lock order everywhere: Exam row first, then Exam_Question.
   ===================================================================== */

-- SELECT -------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_ExamQuestion_Select
    @ExamID     INT = NULL,
    @QuestionID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT eq.ExamID, eq.QuestionID, eq.CourseID, eq.QuestionNo,
           q.QuestionText, q.QuestionType, q.Points
    FROM   dbo.Exam_Question AS eq
    JOIN   dbo.Question      AS q ON q.QuestionID = eq.QuestionID
    WHERE  (@ExamID     IS NULL OR eq.ExamID     = @ExamID)
      AND  (@QuestionID IS NULL OR eq.QuestionID = @QuestionID)
    ORDER BY eq.ExamID, eq.QuestionNo;
END
GO

-- INSERT -------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_ExamQuestion_Insert
    @ExamID     INT,
    @QuestionID INT,
    @QuestionNo INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @ExamID IS NULL OR @QuestionID IS NULL OR @QuestionNo IS NULL OR @QuestionNo <= 0
            THROW 50022, N'Invalid input', 1;

        DECLARE @CourseID INT, @Start DATETIME2(0);

        BEGIN TRANSACTION;

        SELECT @CourseID = CourseID, @Start = Start_Date
        FROM   dbo.Exam WITH (UPDLOCK, HOLDLOCK)
        WHERE  ExamID = @ExamID;

        IF @CourseID IS NULL
            THROW 50001, N'Exam not found', 1;

        IF @Start <= SYSDATETIME()
           OR EXISTS (SELECT 1 FROM dbo.Student_Exam WHERE ExamID = @ExamID)
            THROW 50002, N'Row is in use: the exam has started and its questions cannot be changed', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Question WHERE QuestionID = @QuestionID)
            THROW 50001, N'Question not found', 1;

        -- Rule R1
        IF NOT EXISTS (SELECT 1 FROM dbo.Question
                       WHERE QuestionID = @QuestionID AND CourseID = @CourseID)
            THROW 50043, N'The question does not belong to the exam course (rule R1)', 1;

        IF EXISTS (SELECT 1 FROM dbo.Exam_Question
                   WHERE ExamID = @ExamID AND QuestionNo = @QuestionNo)
            THROW 50003, N'Duplicate: this question number is already used in the exam', 1;

        INSERT INTO dbo.Exam_Question (ExamID, QuestionID, CourseID, QuestionNo)
        VALUES (@ExamID, @QuestionID, @CourseID, @QuestionNo);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

-- UPDATE (only QuestionNo changes) ------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_ExamQuestion_Update
    @ExamID     INT,
    @QuestionID INT,
    @QuestionNo INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @ExamID IS NULL OR @QuestionID IS NULL OR @QuestionNo IS NULL OR @QuestionNo <= 0
            THROW 50022, N'Invalid input', 1;

        DECLARE @Start DATETIME2(0);

        BEGIN TRANSACTION;

        SELECT @Start = Start_Date
        FROM   dbo.Exam WITH (UPDLOCK, HOLDLOCK)
        WHERE  ExamID = @ExamID;

        IF @Start IS NULL
            THROW 50001, N'Row not found', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Exam_Question WITH (UPDLOCK, HOLDLOCK)
                       WHERE ExamID = @ExamID AND QuestionID = @QuestionID)
            THROW 50001, N'Row not found', 1;

        IF @Start <= SYSDATETIME()
           OR EXISTS (SELECT 1 FROM dbo.Student_Exam WHERE ExamID = @ExamID)
            THROW 50002, N'Row is in use: the exam has started and its questions cannot be changed', 1;

        IF EXISTS (SELECT 1 FROM dbo.Exam_Question
                   WHERE ExamID = @ExamID AND QuestionNo = @QuestionNo
                     AND QuestionID <> @QuestionID)
            THROW 50003, N'Duplicate: this question number is already used in the exam', 1;

        UPDATE dbo.Exam_Question
        SET    QuestionNo = @QuestionNo
        WHERE  ExamID = @ExamID AND QuestionID = @QuestionID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO

-- DELETE -------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.usp_ExamQuestion_Delete
    @ExamID     INT,
    @QuestionID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        IF @ExamID IS NULL OR @QuestionID IS NULL
            THROW 50022, N'Invalid input', 1;

        DECLARE @Start DATETIME2(0);

        BEGIN TRANSACTION;

        SELECT @Start = Start_Date
        FROM   dbo.Exam WITH (UPDLOCK, HOLDLOCK)
        WHERE  ExamID = @ExamID;

        IF @Start IS NULL
            THROW 50001, N'Row not found', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Exam_Question WITH (UPDLOCK, HOLDLOCK)
                       WHERE ExamID = @ExamID AND QuestionID = @QuestionID)
            THROW 50001, N'Row not found', 1;

        IF @Start <= SYSDATETIME()
           OR EXISTS (SELECT 1 FROM dbo.Student_Exam WHERE ExamID = @ExamID)
            THROW 50002, N'Row is in use: the exam has started and its questions cannot be changed', 1;

        DELETE FROM dbo.Exam_Question
        WHERE  ExamID = @ExamID AND QuestionID = @QuestionID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        DECLARE @n INT = ERROR_NUMBER(), @m NVARCHAR(2048) = ERROR_MESSAGE();
        IF @n IN (2627, 2601) THROW 50003, N'Duplicate row', 1;
        IF @n = 547 AND @m LIKE N'%REFERENCE constraint%' THROW 50002, N'Row is in use', 1;
        IF @n = 547 THROW 50022, N'Invalid input', 1;
        THROW;
    END CATCH
END
GO
