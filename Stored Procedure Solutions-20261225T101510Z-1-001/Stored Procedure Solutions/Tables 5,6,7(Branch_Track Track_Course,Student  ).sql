

use ITI_Exam_System


select * from student



-------------------------------------------------------------------  SECTION 5 : dbo.Branch_Track 
--------usp_BranchTrack_Select :

create or alter proc usp_BranchTrack_Select @BranchID int = NULL , @TrackID int = NULL
as 
	set nocount on;
	select bt.BranchID,b.Name [Branch_Name],bt.TrackID,t.TrackName [Track_Name]
	from Branch_Track bt join Branch b
		on b.BranchID=bt.BranchID 
		join Track t on t.TrackID=bt.TrackID
	where (@BranchID is null or bt.BranchID=@BranchID) and (@TrackID is null or bt.TrackID=@TrackID) 
	order by bt.BranchID, bt.TrackID;




usp_BranchTrack_Select 


--------usp_BranchTrack_Insert :

create or alter proc usp_BranchTrack_Insert @BranchID int ,@TrackID int
as
	set nocount on;
	begin try 
		insert into Branch_Track(BranchID,TrackID)
		values(@BranchID,@TrackID)
	end try
	
	begin catch
		if error_number () in (2601,2627)
			throw 50003 ,'This track is already offered in this branch' ,1;
		throw; --FK error when Branch/Track does not exist
	end catch 


usp_BranchTrack_Insert 1,9



--------usp_BranchTrack_Update :

create or alter proc usp_BranchTrack_Update @OldBranchID int ,@OldTrackID int,@NewBranchID int ,@NewTrackID int 
as
	set nocount on;
	if not exists (
					select 1 
					from Branch_Track 
					where BranchID=@OldBranchID and TrackID=@OldTrackID
				   )
		throw 50001,'Branch/Track pair not found.', 1;
	if @OldBranchID=@NewBranchID and @OldTrackID=@NewTrackID
		return;

	begin try
		update Branch_Track  
		set BranchID=@NewBranchID , TrackID=@NewTrackID
		where BranchID=@OldBranchID and TrackID=@OldTrackID
	end try 

	begin catch
		if ERROR_NUMBER() in (2601,2627)
			throw 50003,'The new Branch/Track pair already exists.',1;

		IF ERROR_NUMBER() = 547 AND ERROR_MESSAGE() LIKE N'%REFERENCE%'
            throw 50002, 'Branch/Track pair is in use (students, instructors, teaching or exams).', 1;
		throw ;  -- new Branch/Track does not exist
	end catch





 usp_BranchTrack_Update 1,1,9,9



 --------usp_BranchTrack_Delete :


 create or alter proc usp_BranchTrack_Delete @BranchID int ,@TrackID  int
 as
	set nocount on;
	if not exists (
					select 1 
					from Branch_Track
					where BranchID=@BranchID and TrackID=@TrackID
				  )
		throw 50001,'Branch/Track pair not found.',1;

	begin try
		delete from Branch_Track
		where BranchID=@BranchID and TrackID=@TrackID
	end try 

	begin catch
		if error_number()=547 and ERROR_MESSAGE() like '%Reference%'
			throw 50002,'Branch/Track pair is in use (students, instructors, teaching or exams).',1;
		throw;
	end catch




usp_BranchTrack_Delete 1,1





-------------------------------------------------------------------  SECTION 6 : Track_Course (INCLUDES)  


 --------usp_TrackCourse_Select :

create or alter proc dbo.usp_TrackCourse_Select @TrackID int=null ,@CourseID int =null
as
	set nocount on;
	select tc.TrackID,t.TrackName[Track_Name],tc.CourseID,c.Name[Course_Name]
	from Track_Course tc join Track t
		on tc.TrackID=t.TrackID join Course c
		on tc.CourseID=c.CourseID
	where (@TrackID is null or tc.TrackID=@TrackID) and (@CourseID is null or tc.CourseID= @CourseID)
	order by tc.TrackID, tc.CourseID;




usp_TrackCourse_Select 


select * from Track_Course


 --------usp_TrackCourse_Insert:

 create or alter proc usp_TrackCourse_Insert @TrackID int ,@CourseID  int
 as
	set nocount on;
	begin try
		insert into Track_Course
		values(@TrackID,@CourseID)
	end try
	
	begin catch
		if error_number()in(2601,2627)
			throw 50003,'This course is already linked to this track.',1;
		throw;
	end catch


usp_TrackCourse_Insert 1,1




 --------usp_TrackCourse_Update :

 create or alter proc usp_TrackCourse_Update @OldTrackID int,@OldCourseID int ,@NewTrackID int ,@NewCourseID int
 as
	set nocount on;
	if not exists(select 1 from Track_Course where TrackID=@OldTrackID and CourseID=@OldCourseID )
		throw 50001,'Track/Course pair not found.',1;
	if @OldCourseID=@NewCourseID and @OldTrackID=@NewTrackID
		return

	begin try
		update Track_Course
		set TrackID=@NewTrackID ,CourseID =@NewCourseID
		where TrackID=@OldTrackID and CourseID=@OldCourseID
	end try

	begin catch
		if error_number() in(2601,2627)
			throw 50003,'The new Track/Course pair already exists.',1;
		if error_number()=547 and ERROR_MESSAGE()like'%Reference%'
			throw 50002,'Track/Course pair is in use (teaching assignments).',1;
		throw;
	end catch



usp_TrackCourse_Update 1,1,2,2





 --------usp_TrackCourse_Delete
  
 create or alter proc usp_TrackCourse_Delete @TrackID int ,@CourseID int 
 as
	set nocount on;
	if not exists(select 1 from Track_Course where TrackID=@TrackID and CourseID=@CourseID)
		throw 50001,'Track/Course pair not found.',1;

	begin try

		delete from Track_Course
		where TrackID=@TrackID and CourseID=@CourseID

	end try

	begin catch
		if error_number()=547 and ERROR_MESSAGE() like '%Reference%'
			throw 50002,'Track/Course pair is in use (teaching assignments).',1;
		throw;

	end catch





usp_TrackCourse_Delete 1,1






-------------------------------------------------------------------  SECTION 7 : Student   


 --------usp_Student_Select :

 create or alter proc usp_Student_Select @StudentID int = null, @BranchID int = null ,@TrackID int = null
 as
	set nocount on;

	select s.StudentID, s.FirstName, s.LastName, s.Email, s.Gender, s.Phone,
           s.University, s.Faculty, s.Address, s.GPA, s.Status,
           s.BranchID, b.Name [Branch_Name],
           s.TrackID,  t.TrackName[Track_Name]
	from Student s join Track t
	     on s.TrackID=t.TrackID join Branch b
		 on b.BranchID=s.BranchID
	where (@StudentID is null or s.StudentID=@StudentID) 
		  and(@BranchID is null or s.BranchID=@BranchID) 
		  and(@TrackID is null or s.TrackID=@TrackID)
	order by s.StudentID





usp_Student_Select 

usp_Student_Select 1,2,1







 --------usp_Student_Insert :
create or alter proc usp_Student_Insert @FirstName nvarchar(50) ,@LastName nvarchar(50),
										@Email nvarchar(150),@PasswordHash varchar(255),@Gender char(1),@Phone varchar(20)=null,
										@University nvarchar(150)=null,@Faculty nvarchar(150)=null ,@Address nvarchar(250)=null,
										@GPA decimal(3,2)=null ,@Status nvarchar(20)='Active',@BranchID int ,@TrackID int 
										
as
	set nocount on;

	begin try
		insert into Student(FirstName,LastName,Email,PasswordHash,Gender,Phone,University,Faculty,Address,GPA,Status,BranchID,TrackID)
		values(@FirstName,@LastName,@Email,@PasswordHash,@Gender,@Phone,@University,@Faculty,@Address,@GPA,@Status,@BranchID,@TrackID)
		select cast(SCOPE_IDENTITY() as int ) [Student_Id]

	end try 

	begin catch
		if ERROR_NUMBER()in (2601,2627)
			throw 50003,'Student email already exists.',1;
		throw;
	end catch




usp_Student_Insert 'Ali','Marei','Ali@gmail.com','dasdwq8e21231321565','M','01121543554','Aswan','Law','Qena',3.85,'Active',1,1




 --------usp_Student_Update 
 create or alter proc usp_Student_Update @StudentID int,@FirstName nvarchar(50) ,@LastName nvarchar(50),
									   	 @Email nvarchar(150),@Gender char(1),@Phone varchar(20)=null,
										 @University nvarchar(150)=null,@Faculty nvarchar(150)=null ,@Address nvarchar(250)=null,
										 @GPA decimal(3,2)=null ,@Status nvarchar(20),@BranchID int ,@TrackID int ,
										 @PasswordHash varchar(255)=null
 as
	set nocount on;
	declare @OldBranchID int, @OldTrackID int;

    select @OldBranchID = BranchID, @OldTrackID = TrackID
    from   dbo.Student
    where  StudentID = @StudentID;

	if @@ROWCOUNT = 0
		throw 50001,'Student not found.',1;

	-- Branch/Track cannot change once the student has exam attempts
    if (@BranchID <> @OldBranchID OR @TrackID <> @OldTrackID)
       and exists (select  1 from dbo.Student_Exam where StudentID = @StudentID)
        throw 50002, N'Cannot change Branch/Track: the student already has exam attempts.', 1;


	begin try
		update Student 
		set FirstName=@FirstName ,LastName=@LastName,Email=@Email,Gender=@Gender,Phone=@Phone,
			University=@University,Faculty=@Faculty,Address=@Address,GPA=@GPA,
			Status= @Status,BranchID=@BranchID,TrackID=@TrackID,PasswordHash=isnull(@PasswordHash, PasswordHash)
		where StudentID=@StudentID
	end try


	begin catch
		if ERROR_NUMBER()in(2601,2627)
			throw 50003,'Student email already exists.',1;

		if error_number()=547 and ERROR_MESSAGE()like'%Reference%'
			throw 50002,'Cannot change Branch/Track: the student already has exam attempts.',1;
		throw;

	end catch



usp_Student_Update 1, 'Ali', 'Marei', 'Ali@gmail.com', 'M', '01121543554',
                   'Aswan', 'Law', 'Qena', 3.85, 'Active', 1, 1


 --------usp_Student_Delete

create or alter proc usp_Student_Delete @StudentID int
as
	set nocount on;
	if not exists(select 1 from Student where StudentID=@StudentID)
		throw 50001,'Student not found.',1;

	begin try
		delete from Student
		where StudentID=@StudentID
	end try 

	begin catch 
		if error_number()=547 and error_message() like '%Reference%'
			throw 50002,'Student is in use (has exam attempts).',1;
		throw ;
	end catch



 usp_Student_Delete 1



























































































