use ITI_Exam_System





-------------------------------------------------------------Report01:
create or alter proc usp_Rpt_StudentsByTrack @TrackID int ,@BranchID int =null
as
	if not exists (select t.TrackID from Track t where t.TrackID = @TrackID)
		throw 50001,'the track is not exist',1;

	select s.StudentID,concat(s.FirstName,' ',s.LastName)[Full_Name],s.Email,s.Gender,
		   s.Phone,s.University,s.Faculty,s.Address,s.GPA,s.Status,b.Name[Branch_Name],t.TrackName[Track_Name]
	from Student s join Branch_Track bt
		on bt.BranchID=s.BranchID and bt.TrackID=s.TrackID 
		join Branch b on bt.BranchID=b.BranchID 
		join Track t on bt.TrackID=t.TrackID
	where s.TrackID=@TrackID and 
		  (@BranchID is null or s.BranchID=@BranchID)
	order by Full_Name,s.StudentID 




----------Another sol(link branch ,track direct without bridge {branch_track})

create or alter proc usp_Rpt_StudentsByTrack @TrackID int ,@BranchID int =null
as
	if not exists (select t.TrackID from Track t where t.TrackID = @TrackID)
		throw 50001,'the track is not exist',1;

	select s.StudentID,concat(s.FirstName,' ',s.LastName)[Full_Name],s.Email,s.Gender,
		   s.Phone,s.University,s.Faculty,s.Address,s.GPA,s.Status,b.Name[Branch_Name],t.TrackName[Track_Name]
	from Student s join Branch b
		on b.BranchID=s.BranchID 
			join Track t 
		on t.TrackID=s.TrackID
	where s.TrackID=@TrackID and 
		  (@BranchID is null or s.BranchID=@BranchID)
	order by Full_Name,s.StudentID 







exec usp_Rpt_StudentsByTrack @TrackID = 1;                  
exec usp_Rpt_StudentsByTrack @TrackID = 1, @BranchID = 2;   



-------------------------------------------------------------Report02:

create or alter proc usp_Rpt_StudentGrades @StudentID int
as
	if not exists (select s.StudentID from Student s where s.StudentID = @StudentID)
		throw 50013,'the student not exist',1;

	select c.CourseID, c.Name [Course_Name],
		   cast(max(se.Grade * 100.0 / nullif(p.Points,0)) as decimal(5,2)) [Grade_Percent]
	from Student s
		join Branch_Track bt on bt.BranchID = s.BranchID and bt.TrackID = s.TrackID
		join Track t         on t.TrackID = bt.TrackID
		join Track_Course tc on tc.TrackID = t.TrackID
		join Course c        on c.CourseID = tc.CourseID
		left join Exam e     on e.CourseID = c.CourseID
		left join Exam_Branch_Track ebt
			on ebt.ExamID = e.ExamID
		   and ebt.BranchID = bt.BranchID and ebt.TrackID = bt.TrackID
		left join Student_Exam se
			on se.ExamID = ebt.ExamID
		   and se.BranchID = ebt.BranchID and se.TrackID = ebt.TrackID
		   and se.StudentID = s.StudentID
		left join vw_Exam_Points p on p.ExamID = se.ExamID
	where s.StudentID = @StudentID
	group by c.CourseID, c.Name
	order by c.CourseID


	------another sol:
	
CREATE OR ALTER PROCEDURE dbo.usp_Rpt_StudentGrades
    @StudentID INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Student WHERE StudentID = @StudentID)
        THROW 50013, 'Student not found.', 1;

    -- one row per course of the student's track; the latest graded attempt is used
    SELECT c.CourseID, c.Name AS CourseName, g.Earned, g.Possible,
           CAST(g.Earned * 100.0 / NULLIF(g.Possible, 0) AS DECIMAL(5,2)) AS GradePercent
    FROM dbo.Student s
    JOIN dbo.Track_Course tc ON tc.TrackID = s.TrackID
    JOIN dbo.Course c        ON c.CourseID = tc.CourseID
    OUTER APPLY (
        SELECT TOP (1) se.Grade AS Earned, p.Points AS Possible
        FROM dbo.Student_Exam se
        JOIN dbo.Exam e           ON e.ExamID = se.ExamID
        JOIN dbo.vw_Exam_Points p ON p.ExamID = e.ExamID
        WHERE se.StudentID = s.StudentID AND e.CourseID = c.CourseID AND se.Grade IS NOT NULL
        ORDER BY e.Start_Date DESC, e.ExamID DESC
    ) g
    WHERE s.StudentID = @StudentID
    ORDER BY c.CourseID;
END;
GO



exec usp_Rpt_StudentGrades 7;


-------------------------------------------------------------Report 03:

create or alter proc usp_Rpt_InstructorCourses @InstructorID int
as
	if not exists (select i.InstructorID from Instructor i where i.InstructorID = @InstructorID)
		throw 50001,'the instructor is not exists',1;

	select c.Name [Course_Name], count(s.StudentID) [# of students], i.FirstName [ins_name]
	from Instructor i
		join Branch_Track bt      on bt.BranchID = i.BranchID and bt.TrackID = i.TrackID
		join Instructor_Course ic on ic.BranchID = i.BranchID and ic.TrackID = i.TrackID
		                         and ic.InstructorID = i.InstructorID
		join Track_Course tc      on tc.TrackID = ic.TrackID and tc.CourseID = ic.CourseID
		join Course c             on c.CourseID = tc.CourseID
		left join Student s       on s.BranchID = bt.BranchID and s.TrackID = bt.TrackID
	where i.InstructorID=@InstructorID
	group by c.Name, i.FirstName
	order by c.Name


-----------------anthor sol
create or alter proc usp_Rpt_InstructorCourses @InstructorID int
as
	if not exists (select i.InstructorID from Instructor i where i.InstructorID = @InstructorID)
		throw 50001,'the instructor is not exists',1;
	
	select concat(i.FirstName,' ',i.LastName)[ins_fullname],c.CourseID,c.Name[CourseName],t.TrackName,b.Name[BranchName],(select count(s.StudentID)from Student s  where s.BranchID= ic.BranchID and s.TrackID=ic.TrackID)[no of students]
	from Instructor i 
		 join Instructor_Course ic on i.InstructorID =ic.InstructorID and i.BranchID =ic.BranchID and i.TrackID=ic.TrackID
		 join Course c on ic.CourseID=c.CourseID
		 join Branch b on b.BranchID=ic.BranchID 
		 join Track t on t.TrackID =ic.TrackID
	where i.InstructorID =@InstructorID
	order by c.CourseID;



usp_Rpt_InstructorCourses 1


-------------------------------------------------------------Report 04:

create or alter proc usp_Rpt_CourseTopics @CourseID int
as
	if not exists(select c.CourseID from Course c where c.CourseID=@CourseID)
		throw 50001,'the course not exists',1;

	select c.CourseID,c.Name[Course name],t.TopicID,t.Name[Topic name]
	from Course c join Topic t
		on c.CourseID=t.CourseID
	where c.CourseID=@CourseID
	order by t.TopicID


usp_Rpt_CourseTopics 4



-------------------------------------------------------------Report 05:
create or alter proc usp_Rpt_ExamQuestions @ExamID int
as
	if not exists(select e.ExamID from Exam e where e.ExamID=@ExamID)
		throw 50001,'exam not exists',1;

	select eq.ExamID,eq.QuestionNo,q.QuestionID,q.QuestionText,q.QuestionType,
		   q.Points,c.ChoiceNo,c.ChoiceText,c.IsCorrect
	from Exam_Question eq join Question q
			on eq.QuestionID=q.QuestionID and eq.CourseID=q.CourseID
		join Choice c on q.QuestionID=c.QuestionID
	where eq.ExamID=@ExamID
	order by eq.QuestionNo,c.ChoiceNo



 usp_Rpt_ExamQuestions 1


 
-------------------------------------------------------------Report 06:

create or alter proc usp_Rpt_StudentExamAnswers @ExamID  int ,@StudentID int
as
	if not exists(select 1 from Student_Exam se where se.StudentID=@StudentID and se.ExamID=@ExamID)
		throw 50040,'the student not enter the exam',1;

	select eq.QuestionNo, q.QuestionID, q.QuestionText, q.Points,
           sa.ChoiceNo   [StudentChoiceNo],
           sc.ChoiceText [StudentAnswer],
           cc.ChoiceText [CorrectAnswer],
           cast(ISNULL(sc.IsCorrect, 0) as bit) [IsCorrect],
           case when sc.IsCorrect = 1 then q.Points else 0 end  [PointsEarned]
	from Exam_Question eq join Question q on eq.CourseID=q.CourseID and eq.QuestionID=q.QuestionID
		 left join Student_Answer sa ON sa.StudentID = @StudentID and sa.ExamID = eq.ExamID
                                    and sa.QuestionID = eq.QuestionID
         left join Choice sc ON sc.QuestionID = sa.QuestionID and sc.ChoiceNo = sa.ChoiceNo
         left join Choice cc ON cc.QuestionID = q.QuestionID and cc.IsCorrect = 1
    where eq.ExamID = @ExamID
    order by eq.QuestionNo;





usp_Rpt_StudentExamAnswers 1,1





















