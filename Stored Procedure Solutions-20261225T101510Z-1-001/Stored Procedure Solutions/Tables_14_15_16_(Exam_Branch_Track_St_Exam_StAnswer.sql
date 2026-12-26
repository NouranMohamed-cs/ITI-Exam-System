/* =====================================================================
   ITI Online Examination System - Stored Procedures (Sections 4.14 - 4.16)
   Tables : Exam_Branch_Track, Student_Exam, Student_Answer
   Run AFTER the v5 schema script inside the target database
   (no USE statement so it works directly on hosting & local SQL Server).

   Custom error numbers:
     50023        Track does not include the exam course
     50101-50105  Exam_Branch_Track
     50110-50118  Student_Exam
     50120-50124  Student_Answer
     51001-51017  Raised by the v5 schema triggers
   ===================================================================== */

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO


/* =====================================================================
   4.14  EXAM_BRANCH_TRACK (Assigning Exams to Branch & Track) — 4 SPs
   ===================================================================== */

/* ---------- 4.14.1 Select ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_ExamBranchTrack_Select
    @ExamID   INT = NULL,
    @BranchID INT = NULL,
    @TrackID  INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  x.ExamID,
            e.CourseID,
            c.Name       AS CourseName,
            e.ExamType,
            e.Start_Date,
            e.End_Date,
            x.BranchID,
            b.Name       AS BranchName,
            x.TrackID,
            t.TrackName
    FROM dbo.Exam_Branch_Track x
    JOIN dbo.Exam   e ON e.ExamID   = x.ExamID
    JOIN dbo.Course c ON c.CourseID = e.CourseID
    JOIN dbo.Branch b ON b.BranchID = x.BranchID
    JOIN dbo.Track  t ON t.TrackID  = x.TrackID
    WHERE (@ExamID   IS NULL OR x.ExamID   = @ExamID)
      AND (@BranchID IS NULL OR x.BranchID = @BranchID)
      AND (@TrackID  IS NULL OR x.TrackID  = @TrackID)
    ORDER BY x.ExamID, x.BranchID, x.TrackID
    OPTION (RECOMPILE);
END;
GO

/* ---------- 4.14.2 Insert ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_ExamBranchTrack_Insert
    @ExamID   INT,
    @BranchID INT,
    @TrackID  INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CourseID INT = (SELECT CourseID FROM dbo.Exam WHERE ExamID = @ExamID);

    IF @CourseID IS NULL
        THROW 50101, 'Exam not found.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Branch_Track
                   WHERE BranchID = @BranchID AND TrackID = @TrackID)
        THROW 50102, 'This branch does not offer this track.', 1;

    -- Required business rule: track must include the exam's course (Error 50023)
    IF NOT EXISTS (SELECT 1 FROM dbo.Track_Course
                   WHERE TrackID = @TrackID AND CourseID = @CourseID)
        THROW 50023, 'The track does not include the exam course.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Exam_Branch_Track
               WHERE ExamID = @ExamID AND BranchID = @BranchID AND TrackID = @TrackID)
        THROW 50103, 'The exam is already assigned to this branch and track.', 1;

    INSERT INTO dbo.Exam_Branch_Track (ExamID, BranchID, TrackID)
    VALUES (@ExamID, @BranchID, @TrackID);
END;
GO

/* ---------- 4.14.3 Update ----------
   Moves ONE exam assignment. @ExamID is required because the primary key is
   (ExamID, BranchID, TrackID).
   ----------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_ExamBranchTrack_Update
    @OldBranchID INT,
    @OldTrackID  INT,
    @NewBranchID INT,
    @NewTrackID  INT,
    @ExamID      INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dbo.Exam_Branch_Track WITH (UPDLOCK, HOLDLOCK)
                       WHERE ExamID = @ExamID AND BranchID = @OldBranchID AND TrackID = @OldTrackID)
            THROW 50104, 'Exam assignment not found.', 1;

        IF @OldBranchID = @NewBranchID AND @OldTrackID = @NewTrackID
        BEGIN
            COMMIT TRANSACTION;
            RETURN;
        END

        IF EXISTS (SELECT 1 FROM dbo.Student_Exam
                   WHERE ExamID = @ExamID AND BranchID = @OldBranchID AND TrackID = @OldTrackID)
            THROW 50105, 'Students of this branch and track have already started the exam.', 1;

        IF NOT EXISTS (SELECT 1 FROM dbo.Branch_Track
                       WHERE BranchID = @NewBranchID AND TrackID = @NewTrackID)
            THROW 50102, 'This branch does not offer this track.', 1;

        IF NOT EXISTS (SELECT 1
                       FROM dbo.Exam e
                       JOIN dbo.Track_Course tc ON tc.CourseID = e.CourseID
                       WHERE e.ExamID = @ExamID AND tc.TrackID = @NewTrackID)
            THROW 50023, 'The track does not include the exam course.', 1;

        IF EXISTS (SELECT 1 FROM dbo.Exam_Branch_Track
                   WHERE ExamID = @ExamID AND BranchID = @NewBranchID AND TrackID = @NewTrackID)
            THROW 50103, 'The exam is already assigned to this branch and track.', 1;

        UPDATE dbo.Exam_Branch_Track
        SET BranchID = @NewBranchID,
            TrackID  = @NewTrackID
        WHERE ExamID = @ExamID AND BranchID = @OldBranchID AND TrackID = @OldTrackID;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* ---------- 4.14.4 Delete ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_ExamBranchTrack_Delete
    @ExamID   INT,
    @BranchID INT,
    @TrackID  INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Exam_Branch_Track
                   WHERE ExamID = @ExamID AND BranchID = @BranchID AND TrackID = @TrackID)
        THROW 50104, 'Exam assignment not found.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Student_Exam
               WHERE ExamID = @ExamID AND BranchID = @BranchID AND TrackID = @TrackID)
        THROW 50105, 'Students of this branch and track have already started the exam.', 1;

    DELETE FROM dbo.Exam_Branch_Track
    WHERE ExamID = @ExamID AND BranchID = @BranchID AND TrackID = @TrackID;
END;
GO


/* =====================================================================
   4.15  STUDENT_EXAM (Student Exam Attempts) — 4 SPs
   ===================================================================== */

/* ---------- 4.15.1 Select ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentExam_Select
    @StudentID INT = NULL,
    @ExamID    INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  se.StudentID,
            CONCAT(s.FirstName, N' ', s.LastName) AS StudentName,
            se.ExamID,
            e.CourseID,
            c.Name                                AS CourseName,
            e.ExamType,
            se.BranchID,
            b.Name                                AS BranchName,
            se.TrackID,
            t.TrackName,
            se.StartTime,
            se.SubmitTime,
            se.Grade,
            p.Points                              AS TotalPoints
    FROM dbo.Student_Exam se
    JOIN dbo.Student s ON s.StudentID = se.StudentID
    JOIN dbo.Exam    e ON e.ExamID    = se.ExamID
    JOIN dbo.Course  c ON c.CourseID  = e.CourseID
    JOIN dbo.Branch  b ON b.BranchID  = se.BranchID
    JOIN dbo.Track   t ON t.TrackID   = se.TrackID
    LEFT JOIN dbo.vw_Exam_Points p ON p.ExamID = se.ExamID
    WHERE (@StudentID IS NULL OR se.StudentID = @StudentID)
      AND (@ExamID    IS NULL OR se.ExamID    = @ExamID)
    ORDER BY se.ExamID, se.StudentID
    OPTION (RECOMPILE);
END;
GO

/* ---------- 4.15.2 Insert ----------
   Starts an attempt. BranchID and TrackID are copied from Student (rule R3).
   ----------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentExam_Insert
    @StudentID INT,
    @ExamID    INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @BranchID INT,
            @TrackID  INT,
            @Status   NVARCHAR(20),
            @Start    DATETIME2(0),
            @End      DATETIME2(0),
            @Now      DATETIME2(0) = SYSDATETIME();

    SELECT @BranchID = BranchID,
           @TrackID  = TrackID,
           @Status   = Status
    FROM dbo.Student
    WHERE StudentID = @StudentID;

    IF @BranchID IS NULL
        THROW 50110, 'Student not found.', 1;

    IF @Status <> N'Active'
        THROW 50111, 'Only active students can take exams.', 1;

    SELECT @Start = Start_Date,
           @End   = End_Date
    FROM dbo.Exam
    WHERE ExamID = @ExamID;

    IF @Start IS NULL
        THROW 50112, 'Exam not found.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Exam_Branch_Track
                   WHERE ExamID = @ExamID AND BranchID = @BranchID AND TrackID = @TrackID)
        THROW 50113, 'The exam is not assigned to the student''s branch and track.', 1;

    IF @Now < @Start OR @Now >= @End
        THROW 50114, 'The exam is not open now.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Student_Exam
               WHERE StudentID = @StudentID AND ExamID = @ExamID)
        THROW 50115, 'The student already has an attempt for this exam.', 1;

    -- Pass @Now explicitly so the checked timestamp matches the inserted StartTime
    INSERT INTO dbo.Student_Exam (StudentID, ExamID, BranchID, TrackID, StartTime)
    VALUES (@StudentID, @ExamID, @BranchID, @TrackID, @Now);

    EXEC dbo.usp_StudentExam_Select @StudentID = @StudentID, @ExamID = @ExamID;
END;
GO

/* ---------- 4.15.3 Update ----------
   The v5 schema makes Grade automatic, StartTime fixed, and SubmitTime write-once.
   NULL = keep as is. A @Grade or @StartTime differing from the stored value is rejected.
   ----------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentExam_Update
    @StudentID  INT,
    @ExamID     INT,
    @Grade      DECIMAL(6,2) = NULL,
    @StartTime  DATETIME2(0) = NULL,
    @SubmitTime DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurGrade  DECIMAL(6,2),
            @CurStart  DATETIME2(0),
            @CurSubmit DATETIME2(0),
            @Deadline  DATETIME2(0);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT  @CurGrade  = se.Grade,
                @CurStart  = se.StartTime,
                @CurSubmit = se.SubmitTime,
                @Deadline  = CASE WHEN DATEADD(MINUTE, e.Duration, se.StartTime) < e.End_Date
                                  THEN DATEADD(MINUTE, e.Duration, se.StartTime)
                                  ELSE e.End_Date END
        FROM dbo.Student_Exam se WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.Exam e ON e.ExamID = se.ExamID
        WHERE se.StudentID = @StudentID
          AND se.ExamID    = @ExamID;

        IF @CurStart IS NULL
            THROW 50116, 'Exam attempt not found.', 1;

        IF @Grade IS NOT NULL AND (@CurGrade IS NULL OR @Grade <> @CurGrade)
            THROW 50117, 'Grade is calculated automatically and cannot be set manually.', 1;

        IF @StartTime IS NOT NULL AND @StartTime <> @CurStart
            THROW 50117, 'StartTime cannot be changed.', 1;

        IF @SubmitTime IS NOT NULL
        BEGIN
            IF @CurSubmit IS NOT NULL AND @SubmitTime <> @CurSubmit
                THROW 50117, 'The attempt is already submitted.', 1;

            IF @CurSubmit IS NULL
            BEGIN
                IF @SubmitTime < @CurStart
                   OR @SubmitTime > @Deadline
                   OR @SubmitTime > DATEADD(SECOND, 2, SYSDATETIME())
                    THROW 50118, 'SubmitTime must be after StartTime, not in the future, and not after the deadline.', 1;

                -- Only updates SubmitTime so trg_StudentExam_CalcGrade calculates Grade cleanly
                UPDATE dbo.Student_Exam
                SET SubmitTime = @SubmitTime
                WHERE StudentID = @StudentID
                  AND ExamID    = @ExamID;
            END
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;

    EXEC dbo.usp_StudentExam_Select @StudentID = @StudentID, @ExamID = @ExamID;
END;
GO

/* ---------- 4.15.4 Delete ----------
   Removes the attempt's answers first, then the attempt (admin action).
   ----------------------------------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentExam_Delete
    @StudentID INT,
    @ExamID    INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.Student_Exam WITH (UPDLOCK, HOLDLOCK)
            WHERE StudentID = @StudentID
              AND ExamID    = @ExamID
        )
            THROW 50116, 'Exam attempt not found.', 1;

        -- Required by trg_StudentAnswer_CheckAttempt (51002) and trg_StudentExam_ProtectDelete (51017)
        EXEC sys.sp_set_session_context @key = N'AllowAttemptDelete', @value = 1;

        DELETE FROM dbo.Student_Answer
        WHERE StudentID = @StudentID
          AND ExamID    = @ExamID;

        DELETE FROM dbo.Student_Exam
        WHERE StudentID = @StudentID
          AND ExamID    = @ExamID;

        EXEC sys.sp_set_session_context @key = N'AllowAttemptDelete', @value = NULL;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        -- Session context is not rolled back, so it must always be cleared here too
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        EXEC sys.sp_set_session_context @key = N'AllowAttemptDelete', @value = NULL;
        THROW;
    END CATCH;
END;
GO


/* =====================================================================
   4.16  STUDENT_ANSWER (Admin CRUD; students use usp_Exam_SubmitAnswer)
   ===================================================================== */

/* ---------- 4.16.1 Select ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentAnswer_Select
    @StudentID  INT = NULL,
    @ExamID     INT = NULL,
    @QuestionID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT  sa.StudentID,
            CONCAT(s.FirstName, N' ', s.LastName) AS StudentName,
            sa.ExamID,
            eq.QuestionNo,
            sa.QuestionID,
            q.QuestionText,
            q.QuestionType,
            q.Points,
            sa.ChoiceNo,
            c.ChoiceText,
            c.IsCorrect
    FROM dbo.Student_Answer sa
    JOIN dbo.Student       s  ON s.StudentID   = sa.StudentID
    JOIN dbo.Exam_Question eq ON eq.ExamID     = sa.ExamID
                             AND eq.QuestionID = sa.QuestionID
    JOIN dbo.Question      q  ON q.QuestionID  = sa.QuestionID
    JOIN dbo.Choice        c  ON c.QuestionID  = sa.QuestionID
                             AND c.ChoiceNo    = sa.ChoiceNo
    WHERE (@StudentID  IS NULL OR sa.StudentID  = @StudentID)
      AND (@ExamID     IS NULL OR sa.ExamID     = @ExamID)
      AND (@QuestionID IS NULL OR sa.QuestionID = @QuestionID)
    ORDER BY sa.ExamID, sa.StudentID, eq.QuestionNo
    OPTION (RECOMPILE);
END;
GO

/* ---------- 4.16.2 Insert ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentAnswer_Insert
    @StudentID  INT,
    @ExamID     INT,
    @QuestionID INT,
    @ChoiceNo   INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Student_Exam
                   WHERE StudentID = @StudentID AND ExamID = @ExamID)
        THROW 50120, 'Exam attempt not found.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Exam_Question
                   WHERE ExamID = @ExamID AND QuestionID = @QuestionID)
        THROW 50121, 'The question is not part of this exam.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Choice
                   WHERE QuestionID = @QuestionID AND ChoiceNo = @ChoiceNo)
        THROW 50122, 'The choice does not belong to this question.', 1;

    IF EXISTS (SELECT 1 FROM dbo.Student_Answer
               WHERE StudentID = @StudentID AND ExamID = @ExamID AND QuestionID = @QuestionID)
        THROW 50123, 'The question is already answered; use the Update procedure.', 1;

    -- trg_StudentAnswer_CheckAttempt rejects submitted or expired attempts (51002)
    INSERT INTO dbo.Student_Answer (StudentID, ExamID, QuestionID, ChoiceNo)
    VALUES (@StudentID, @ExamID, @QuestionID, @ChoiceNo);
END;
GO

/* ---------- 4.16.3 Update ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentAnswer_Update
    @StudentID  INT,
    @ExamID     INT,
    @QuestionID INT,
    @ChoiceNo   INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Student_Answer
                   WHERE StudentID = @StudentID AND ExamID = @ExamID AND QuestionID = @QuestionID)
        THROW 50124, 'Answer not found.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.Choice
                   WHERE QuestionID = @QuestionID AND ChoiceNo = @ChoiceNo)
        THROW 50122, 'The choice does not belong to this question.', 1;

    -- trg_StudentAnswer_CheckAttempt rejects submitted or expired attempts (51002)
    UPDATE dbo.Student_Answer
    SET ChoiceNo = @ChoiceNo
    WHERE StudentID  = @StudentID
      AND ExamID     = @ExamID
      AND QuestionID = @QuestionID;
END;
GO

/* ---------- 4.16.4 Delete ---------- */
CREATE OR ALTER PROCEDURE dbo.usp_StudentAnswer_Delete
    @StudentID  INT,
    @ExamID     INT,
    @QuestionID INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Student_Answer
                   WHERE StudentID = @StudentID AND ExamID = @ExamID AND QuestionID = @QuestionID)
        THROW 50124, 'Answer not found.', 1;

    -- trg_StudentAnswer_CheckAttempt rejects submitted or expired attempts (51002)
    DELETE FROM dbo.Student_Answer
    WHERE StudentID  = @StudentID
      AND ExamID     = @ExamID
      AND QuestionID = @QuestionID;
END;
GO

-- Verify: this should return 12 rows
SELECT name, create_date, modify_date
FROM sys.procedures
WHERE name LIKE N'usp[_]ExamBranchTrack[_]%'
   OR name LIKE N'usp[_]StudentExam[_]%'
   OR name LIKE N'usp[_]StudentAnswer[_]%'
ORDER BY name;
GO
