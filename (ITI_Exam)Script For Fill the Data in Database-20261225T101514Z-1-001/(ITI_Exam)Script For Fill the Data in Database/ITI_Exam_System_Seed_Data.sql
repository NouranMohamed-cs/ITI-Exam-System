/* =====================================================================
   ITI Online Examination System - Complete Seed Dataset (T-SQL)
   Compatible with: db88898.databaseasp.net & Local SQL Server
   Includes:
     - 5 ITI Branches, 5 Tracks, 8 Branch_Track Offers
     - 8 Courses, 32 Topics, 19 Track_Course Mappings
     - All 43 Real Cohort Students & 10 Instructors (18 Teaching Assignments)
     - 34 Technical Questions & 108 Choices (MCQ & TrueFalse)
     - 8 Exams (5 Past Normal, 1 Past Corrective, 1 Live Open, 1 Future)
     - 62 Student_Exam Attempts & 273 Student_Answer Rows
     - Automatic Grade Calculation via trg_StudentExam_CalcGrade
   ===================================================================== */

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    /* -----------------------------------------------------------------
       0) Temporarily disable triggers during cleanup & historical load
       ----------------------------------------------------------------- */
    ALTER TABLE dbo.Student_Answer DISABLE TRIGGER ALL;
    ALTER TABLE dbo.Student_Exam   DISABLE TRIGGER ALL;
    ALTER TABLE dbo.Exam_Question  DISABLE TRIGGER ALL;
    ALTER TABLE dbo.Exam           DISABLE TRIGGER ALL;
    ALTER TABLE dbo.Choice         DISABLE TRIGGER ALL;
    ALTER TABLE dbo.Question       DISABLE TRIGGER ALL;

    /* Clean existing rows in reverse FK dependency order (idempotent) */
    DELETE FROM dbo.Student_Answer;
    DELETE FROM dbo.Student_Exam;
    DELETE FROM dbo.Exam_Branch_Track;
    DELETE FROM dbo.Exam_Question;
    DELETE FROM dbo.Exam;
    DELETE FROM dbo.Choice;
    DELETE FROM dbo.Question;
    DELETE FROM dbo.Instructor_Course;
    DELETE FROM dbo.Instructor;
    DELETE FROM dbo.Student;
    DELETE FROM dbo.Track_Course;
    DELETE FROM dbo.Branch_Track;
    DELETE FROM dbo.Topic;
    DELETE FROM dbo.Course;
    DELETE FROM dbo.Track;
    DELETE FROM dbo.Branch;

    /* Re-enable integrity triggers on Question, Choice, and Student_Exam;
       keep Exam, Exam_Question, and Student_Answer triggers disabled while
       loading historical past-dated exams and answers */
    ALTER TABLE dbo.Question       ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Choice         ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Student_Exam   ENABLE TRIGGER ALL;

    /* -----------------------------------------------------------------
       1) BRANCH (5 ITI Branches)
       ----------------------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Branch ON;
    INSERT INTO dbo.Branch (BranchID, Name, Location, Phone) VALUES
        (1, N'Smart Village', N'B148, Smart Village, Km 28 Cairo-Alexandria Desert Rd, Giza', '0235355656'),
        (2, N'Assiut', N'Assiut University Network Information Center, Assiut', '0882374264'),
        (3, N'Minia', N'Minia University Campus, New Minia, Minia', '0862342580'),
        (4, N'Alexandria', N'1 Mahmoud Said St, El-Shohada Sq, Alexandria', '033906924'),
        (5, N'Mansoura', N'Mansoura University Campus, El-Gomhoria St, Dakahlia', '0502202748');
    SET IDENTITY_INSERT dbo.Branch OFF;

    /* -----------------------------------------------------------------
       2) TRACK (5 ITI Tracks)
       ----------------------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Track ON;
    INSERT INTO dbo.Track (TrackID, TrackName, TrackDescription) VALUES
        (1, N'Business Intelligence & Data Analytics', N'SQL Server, Data Warehousing, ETL (SSIS), SSAS, DAX, Power BI, and enterprise data analytics.'),
        (2, N'Data Engineering & AI', N'Python, SQL, Big Data processing, Spark, cloud data pipelines, and machine learning workflows.'),
        (3, N'Full Stack Web Development (.NET)', N'C#, OOP, LINQ, EF Core, ASP.NET Core Web API, SQL Server, and modern frontend frameworks.'),
        (4, N'Full Stack Web Development (Python)', N'Python, Django, FastAPI, REST APIs, relational databases, Docker, and modern web architecture.'),
        (5, N'Software Testing & Quality Assurance', N'ISTQB fundamentals, manual testing, API automation, Selenium, performance testing, and SQL.');
    SET IDENTITY_INSERT dbo.Track OFF;

    /* -----------------------------------------------------------------
       3) COURSE (8 Courses)
       ----------------------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Course ON;
    INSERT INTO dbo.Course (CourseID, Name, Points, Hours) VALUES
        (1, N'Advanced SQL Server & T-SQL', 100, 48),
        (2, N'Database Design & Relational Mapping', 100, 36),
        (3, N'Data Warehousing & ETL (SSIS)', 100, 42),
        (4, N'Power BI & DAX Analytics', 100, 45),
        (5, N'Python for Data & Backend', 100, 42),
        (6, N'C# & Object-Oriented Programming', 100, 54),
        (7, N'ASP.NET Core Web API & EF Core', 100, 60),
        (8, N'Software Testing & API Automation', 100, 40);
    SET IDENTITY_INSERT dbo.Course OFF;

    /* -----------------------------------------------------------------
       4) TOPIC (32 Topics - 4 per Course)
       ----------------------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Topic ON;
    INSERT INTO dbo.Topic (TopicID, Name, CourseID) VALUES
        (1, N'Window Functions, Ranking & Analytical Queries', 1),
        (2, N'Stored Procedures, Functions & Dynamic SQL', 1),
        (3, N'DML Triggers, Transactions & Isolation Levels', 1),
        (4, N'Clustered, Non-Clustered & Filtered Indexes', 1),
        (5, N'Entity-Relationship Modeling (ERD & EERD)', 2),
        (6, N'Relational Schema Mapping & Weak Entities', 2),
        (7, N'Functional Dependencies & Normalization (1NF to BCNF)', 2),
        (8, N'Referential Integrity & Composite Foreign Keys', 2),
        (9, N'Dimensional Modeling: Star & Snowflake Schemas', 3),
        (10, N'Slowly Changing Dimensions (SCD Types 1, 2 & 3)', 3),
        (11, N'SSIS Control Flow, Data Flow & Transformations', 3),
        (12, N'Incremental Data Loading & Change Data Capture', 3),
        (13, N'Power Query Data Transformation & M Language', 4),
        (14, N'Semantic Data Modeling & Relationship Cardinality', 4),
        (15, N'DAX Filter Context, Row Context & CALCULATE', 4),
        (16, N'Time Intelligence & Interactive Executive Dashboards', 4),
        (17, N'Python Data Structures, Comprehensions & OOP', 5),
        (18, N'Data Manipulation with NumPy & Pandas', 5),
        (19, N'Database Connectivity & ORM Integration', 5),
        (20, N'Building RESTful Services with FastAPI', 5),
        (21, N'Encapsulation, Inheritance, Polymorphism & Abstraction', 6),
        (22, N'Interfaces, Generics, Delegates & Events', 6),
        (23, N'LINQ Queries & Asynchronous Programming (async/await)', 6),
        (24, N'SOLID Principles & Clean Code Fundamentals', 6),
        (25, N'RESTful Routing, Middleware & Dependency Injection', 7),
        (26, N'Entity Framework Core Migrations & LINQ-to-Entities', 7),
        (27, N'JWT Authentication & Role-Based Authorization', 7),
        (28, N'Unit of Work, Repository Pattern & API Validation', 7),
        (29, N'SDLC, STLC & Test Case Design Techniques', 8),
        (30, N'Defect Life Cycle, Severity vs Priority & Bug Reporting', 8),
        (31, N'REST API Testing with Postman & Newman Automation', 8),
        (32, N'UI Test Automation with Selenium WebDriver', 8);
    SET IDENTITY_INSERT dbo.Topic OFF;

    /* -----------------------------------------------------------------
       5) BRANCH_TRACK (8 Active Branch-Track Offers)
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Branch_Track (BranchID, TrackID) VALUES
        (1, 1),
        (2, 1),
        (3, 1),
        (2, 2),
        (1, 3),
        (3, 3),
        (4, 4),
        (5, 5);

    /* -----------------------------------------------------------------
       6) TRACK_COURSE (19 Curriculum Mappings)
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Track_Course (TrackID, CourseID) VALUES
        (1, 1),
        (1, 2),
        (1, 3),
        (1, 4),
        (1, 5),
        (2, 1),
        (2, 2),
        (2, 3),
        (2, 5),
        (3, 1),
        (3, 2),
        (3, 6),
        (3, 7),
        (4, 1),
        (4, 2),
        (4, 5),
        (5, 1),
        (5, 2),
        (5, 8);

    /* -----------------------------------------------------------------
       7) STUDENT (All 43 Cohort Students)
       ----------------------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Student ON;
    INSERT INTO dbo.Student (StudentID, FirstName, LastName, Email, PasswordHash, Gender, Phone, University, Faculty, Address, GPA, Status, BranchID, TrackID) VALUES
        ( 1, N'Areej', N'Salah Ali Mohamed', N'areej.salah@iti.gov.eg', '$2b$12$ITI2026StudentHash01x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01011223301', N'Cairo University', N'Computers and Artificial Intelligence', N'Dokki, Giza', 3.78, N'Active', 1, 1),
        ( 2, N'Hana', N'SeragElDeen AbdelAziz Ahmed', N'hana.serageldeen@iti.gov.eg', '$2b$12$ITI2026StudentHash02x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01011223302', N'Ain Shams University', N'Computer and Information Sciences', N'Nasr City, Cairo', 3.85, N'Active', 1, 1),
        ( 3, N'Islam', N'Muhammad Abdul Hamid Omar', N'islam.omar@iti.gov.eg', '$2b$12$ITI2026StudentHash03x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01011223303', N'Helwan University', N'Computers and Artificial Intelligence', N'Maadi, Cairo', 3.52, N'Active', 1, 1),
        ( 4, N'Mariam', N'Maher Zakaria', N'mariam.maher@iti.gov.eg', '$2b$12$ITI2026StudentHash04x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01011223304', N'Cairo University', N'Commerce - Business Information Systems', N'6th of October, Giza', 3.66, N'Active', 1, 1),
        ( 5, N'Mariam', N'Mohamed Thabet', N'mariam.thabet@iti.gov.eg', '$2b$12$ITI2026StudentHash05x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01011223305', N'Ain Shams University', N'Engineering', N'Heliopolis, Cairo', 3.74, N'Active', 1, 1),
        ( 6, N'Mariam', N'Yousry Youssef Mohany', N'mariam.yousry@iti.gov.eg', '$2b$12$ITI2026StudentHash06x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01011223306', N'Cairo University', N'Science - Computer Science', N'Haram, Giza', 3.60, N'Active', 1, 1),
        ( 7, N'Mariem', N'Mohsen Shawky Shaker', N'mariem.mohsen@iti.gov.eg', '$2b$12$ITI2026StudentHash07x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01011223307', N'Benha University', N'Computers and Artificial Intelligence', N'Shubra, Cairo', 3.15, N'Active', 1, 1),
        ( 8, N'Marina', N'Ashraf Churchill Tadros', N'marina.tadros@iti.gov.eg', '$2b$12$ITI2026StudentHash08x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01222334408', N'Assiut University', N'Computers and Information', N'Assiut City, Assiut', 3.88, N'Active', 2, 1),
        ( 9, N'Maryem', N'Gamal Qurany Ali', N'maryem.qurany@iti.gov.eg', '$2b$12$ITI2026StudentHash09x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01022334409', N'Assiut University', N'Computers and Information', N'Manfalut, Assiut', 3.62, N'Active', 2, 1),
        (10, N'Mena', N'Nader Nassem Isaac', N'mena.isaac@iti.gov.eg', '$2b$12$ITI2026StudentHash10x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01222334410', N'Assiut University', N'Engineering', N'Assiut City, Assiut', 3.70, N'Active', 2, 1),
        (11, N'Menna', N'Mohammad Abdussamad', N'menna.abdussamad@iti.gov.eg', '$2b$12$ITI2026StudentHash11x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01122334411', N'Sohag University', N'Computers and Artificial Intelligence', N'Sohag City, Sohag', 3.55, N'Active', 2, 1),
        (12, N'Mostafa', N'Kamal Mohamed Hassanin', N'mostafa.hassanin@iti.gov.eg', '$2b$12$ITI2026StudentHash12x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01022334412', N'Assiut University', N'Commerce - MIS', N'Dairut, Assiut', 3.48, N'Active', 2, 1),
        (13, N'Osama', N'Rafat Samuel Atta', N'osama.atta@iti.gov.eg', '$2b$12$ITI2026StudentHash13x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01222334413', N'Assiut University', N'Computers and Information', N'Abnub, Assiut', 3.79, N'Active', 2, 1),
        (14, N'Ereen', N'Nashed Eisa Samour', N'ereen.samour@iti.gov.eg', '$2b$12$ITI2026StudentHash14x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01222334414', N'Assiut University', N'Science - Mathematics & CS', N'Assiut City, Assiut', 3.64, N'Active', 2, 1),
        (15, N'Ahmed', N'Gamal Ahmed Abdel Ghaffar', N'ahmed.abdelghaffar@iti.gov.eg', '$2b$12$ITI2026StudentHash15x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01022334415', N'South Valley University', N'Computers and Information', N'Qena City, Qena', 3.08, N'Active', 2, 1),
        (16, N'Elshaimaa', N'Walid Talat', N'elshaimaa.talat@iti.gov.eg', '$2b$12$ITI2026StudentHash16x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01033445516', N'Minia University', N'Computers and Information', N'New Minia, Minia', 3.81, N'Active', 3, 1),
        (17, N'Andrew', N'Emad Jamil Mehani', N'andrew.mehani@iti.gov.eg', '$2b$12$ITI2026StudentHash17x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01233445517', N'Minia University', N'Computers and Information', N'Minia City, Minia', 3.92, N'Active', 3, 1),
        (18, N'Andrew', N'Maged Salip Zakher', N'andrew.zakher@iti.gov.eg', '$2b$12$ITI2026StudentHash18x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01233445518', N'Minia University', N'Engineering', N'Mallawi, Minia', 3.76, N'Active', 3, 1),
        (19, N'Basmalla', N'Mohamed Salah Eldin Ahmed', N'basmalla.salaheldin@iti.gov.eg', '$2b$12$ITI2026StudentHash19x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01133445519', N'Beni-Suef University', N'Computers and Artificial Intelligence', N'Beni-Suef City', 3.69, N'Active', 3, 1),
        (20, N'Jannah', N'Ayman Abd El Raouf Khallaf', N'jannah.khallaf@iti.gov.eg', '$2b$12$ITI2026StudentHash20x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01033445520', N'Minia University', N'Computers and Information', N'Samalut, Minia', 3.73, N'Active', 3, 1),
        (21, N'Zainab', N'Mohamed Thabet', N'zainab.thabet@iti.gov.eg', '$2b$12$ITI2026StudentHash21x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01133445521', N'Minia University', N'Science - Computer Science', N'Beni Mazar, Minia', 3.58, N'Active', 3, 1),
        (22, N'Salma', N'Nabil Rabea Mohmmed', N'salma.rabea@iti.gov.eg', '$2b$12$ITI2026StudentHash22x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01033445522', N'Fayoum University', N'Computers and Artificial Intelligence', N'Fayoum City, Fayoum', 3.67, N'Active', 3, 1),
        (23, N'Sofia', N'Faik Khalil Abdullah', N'sofia.abdullah@iti.gov.eg', '$2b$12$ITI2026StudentHash23x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01244556623', N'Assiut University', N'Computers and Information', N'Assiut City, Assiut', 3.84, N'Active', 2, 2),
        (24, N'Diaa', N'Abdelhafez Marei Hemed', N'diaa.hemed@iti.gov.eg', '$2b$12$ITI2026StudentHash24x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01044556624', N'Assiut University', N'Engineering - Computer & Systems', N'Abu Tig, Assiut', 3.71, N'Active', 2, 2),
        (25, N'Amr', N'Ayman Hussain Ahmed', N'amr.hussain@iti.gov.eg', '$2b$12$ITI2026StudentHash25x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01144556625', N'Sohag University', N'Computers and Artificial Intelligence', N'Tahta, Sohag', 3.49, N'Active', 2, 2),
        (26, N'Caroline', N'Atef Maged Nashed', N'caroline.nashed@iti.gov.eg', '$2b$12$ITI2026StudentHash26x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01244556626', N'Assiut University', N'Computers and Information', N'Assiut City, Assiut', 3.89, N'Active', 2, 2),
        (27, N'Kerolos', N'Osama Fawzy Fahim', N'kerolos.fahim@iti.gov.eg', '$2b$12$ITI2026StudentHash27x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01244556627', N'Assiut University', N'Computers and Information', N'El-Qusiya, Assiut', 3.63, N'Active', 2, 2),
        (28, N'Marvel', N'Reda Farag Kalam', N'marvel.kalam@iti.gov.eg', '$2b$12$ITI2026StudentHash28x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01244556628', N'Minia University', N'Computers and Information', N'Maghagha, Minia', 3.77, N'Active', 2, 2),
        (29, N'Marvy', N'Atef William Samaan', N'marvy.samaan@iti.gov.eg', '$2b$12$ITI2026StudentHash29x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01255667729', N'Ain Shams University', N'Computer and Information Sciences', N'Shubra, Cairo', 3.82, N'Active', 1, 3),
        (30, N'Mohamed', N'Emad Ali Omar', N'mohamed.emad@iti.gov.eg', '$2b$12$ITI2026StudentHash30x9KpLmQ8vR2tW5yN1zF4cB7jH', 'M', '01055667730', N'Cairo University', N'Engineering', N'Mohandessin, Giza', 3.68, N'Active', 1, 3),
        (31, N'Mariam', N'Nazmy Thapt Wahba', N'mariam.wahba@iti.gov.eg', '$2b$12$ITI2026StudentHash31x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01255667731', N'Helwan University', N'Computers and Artificial Intelligence', N'Helwan, Cairo', 3.75, N'Active', 1, 3),
        (32, N'Mennat Allah', N'Ramadan Abdallah Moshref', N'mennatallah.moshref@iti.gov.eg', '$2b$12$ITI2026StudentHash32x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01155667732', N'Cairo University', N'Computers and Artificial Intelligence', N'Faisal, Giza', 3.59, N'Active', 1, 3),
        (33, N'Nouran', N'Mohamed Mohamed Elkotby', N'nouran.elkotby@iti.gov.eg', '$2b$12$ITI2026StudentHash33x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01055667733', N'Ain Shams University', N'Computer and Information Sciences', N'New Cairo, Cairo', 3.86, N'Active', 1, 3),
        (34, N'Nourhan', N'Hamdy Awad Ahmed', N'nourhan.awad@iti.gov.eg', '$2b$12$ITI2026StudentHash34x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01066778834', N'Minia University', N'Computers and Information', N'Minia City, Minia', 3.65, N'Active', 3, 3),
        (35, N'Hana', N'Salah Masood Mohamed', N'hana.masood@iti.gov.eg', '$2b$12$ITI2026StudentHash35x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01166778835', N'Beni-Suef University', N'Computers and Artificial Intelligence', N'Nasser, Beni-Suef', 3.72, N'Active', 3, 3),
        (36, N'Wafaa', N'Abdo Mahboub', N'wafaa.mahboub@iti.gov.eg', '$2b$12$ITI2026StudentHash36x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01066778836', N'Minia University', N'Science - Computer Science', N'Abu Qurqas, Minia', 3.54, N'Active', 3, 3),
        (37, N'Yasmin', N'Sofian Abdelshakour Tawfik', N'yasmin.tawfik@iti.gov.eg', '$2b$12$ITI2026StudentHash37x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01166778837', N'Minia University', N'Computers and Information', N'New Minia, Minia', 3.80, N'Active', 3, 3),
        (38, N'Nayera', N'Ehab Mahmoud Mohammed', N'nayera.mahmoud@iti.gov.eg', '$2b$12$ITI2026StudentHash38x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01077889938', N'Alexandria University', N'Computers and Data Science', N'Smouha, Alexandria', 3.83, N'Active', 4, 4),
        (39, N'Nouran', N'Muhammad Tmam Ali', N'nouran.tmam@iti.gov.eg', '$2b$12$ITI2026StudentHash39x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01277889939', N'Alexandria University', N'Engineering - Computer & Systems', N'Sidi Gaber, Alexandria', 3.71, N'Active', 4, 4),
        (40, N'Rahma', N'Salah Mahmoud Gad', N'rahma.gad@iti.gov.eg', '$2b$12$ITI2026StudentHash40x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01077889940', N'Damanhour University', N'Computers and Information', N'Damanhour, Beheira', 3.61, N'Active', 4, 4),
        (41, N'Sama', N'Mostafa Shafik Khalaf', N'sama.khalaf@iti.gov.eg', '$2b$12$ITI2026StudentHash41x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01088990041', N'Mansoura University', N'Computers and Information', N'Mansoura, Dakahlia', 3.87, N'Active', 5, 5),
        (42, N'Sara', N'Khaled Hassan Abdulatif', N'sara.abdulatif@iti.gov.eg', '$2b$12$ITI2026StudentHash42x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01188990042', N'Zagazig University', N'Computers and Informatics', N'Zagazig, Sharqia', 3.69, N'Active', 5, 5),
        (43, N'Walaa', N'Nasser Mohammed Youssef', N'walaa.youssef@iti.gov.eg', '$2b$12$ITI2026StudentHash43x9KpLmQ8vR2tW5yN1zF4cB7jH', 'F', '01088990043', N'Mansoura University', N'Computers and Information', N'Talkha, Dakahlia', 3.74, N'Active', 5, 5);
    SET IDENTITY_INSERT dbo.Student OFF;

    /* -----------------------------------------------------------------
       8) INSTRUCTOR (10 Instructors - including 1 Visiting Consultant)
       ----------------------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Instructor ON;
    INSERT INTO dbo.Instructor (InstructorID, FirstName, LastName, Email, Gender, Phone, PasswordHash, BranchID, TrackID) VALUES
        ( 1, N'Tariq', N'El-Mansoury', N'tariq.elmansoury@iti.gov.eg', 'M', '01090001101', '$2b$12$ITI2026InstrHash01a7BcDeFgHiJkLmNoPqRsTuVw', 1, 1),
        ( 2, N'Dina', N'Abdelrahman', N'dina.abdelrahman@iti.gov.eg', 'F', '01090001102', '$2b$12$ITI2026InstrHash02a7BcDeFgHiJkLmNoPqRsTuVw', 1, 1),
        ( 3, N'Hossam', N'El-Shazly', N'hossam.elshazly@iti.gov.eg', 'M', '01090001103', '$2b$12$ITI2026InstrHash03a7BcDeFgHiJkLmNoPqRsTuVw', 2, 1),
        ( 4, N'Noha', N'El-Gendy', N'noha.elgendy@iti.gov.eg', 'F', '01090001104', '$2b$12$ITI2026InstrHash04a7BcDeFgHiJkLmNoPqRsTuVw', 3, 1),
        ( 5, N'Karim', N'Abdel-Aal', N'karim.abdelaal@iti.gov.eg', 'M', '01090001105', '$2b$12$ITI2026InstrHash05a7BcDeFgHiJkLmNoPqRsTuVw', 2, 2),
        ( 6, N'Sherif', N'Mahmoud', N'sherif.mahmoud@iti.gov.eg', 'M', '01090001106', '$2b$12$ITI2026InstrHash06a7BcDeFgHiJkLmNoPqRsTuVw', 1, 3),
        ( 7, N'Rania', N'Fathy', N'rania.fathy@iti.gov.eg', 'F', '01090001107', '$2b$12$ITI2026InstrHash07a7BcDeFgHiJkLmNoPqRsTuVw', 3, 3),
        ( 8, N'Yasser', N'Nabil', N'yasser.nabil@iti.gov.eg', 'M', '01090001108', '$2b$12$ITI2026InstrHash08a7BcDeFgHiJkLmNoPqRsTuVw', 4, 4),
        ( 9, N'Mona', N'Zaki-Eldin', N'mona.zakieldin@iti.gov.eg', 'F', '01090001109', '$2b$12$ITI2026InstrHash09a7BcDeFgHiJkLmNoPqRsTuVw', 5, 5),
        (10, N'Sameh', N'El-Kholy', N'sameh.elkholy@iti.gov.eg', 'M', '01090001110', '$2b$12$ITI2026InstrHash10a7BcDeFgHiJkLmNoPqRsTuVw', NULL, NULL);
    SET IDENTITY_INSERT dbo.Instructor OFF;

    /* -----------------------------------------------------------------
       9) INSTRUCTOR_COURSE (18 Teaching Assignments)
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Instructor_Course (BranchID, TrackID, CourseID, InstructorID) VALUES
        (1, 1, 1, 1),
        (1, 1, 3, 1),
        (1, 1, 2, 2),
        (1, 1, 4, 2),
        (2, 1, 1, 3),
        (2, 1, 4, 3),
        (3, 1, 1, 4),
        (3, 1, 2, 4),
        (2, 2, 3, 5),
        (2, 2, 5, 5),
        (1, 3, 6, 6),
        (1, 3, 7, 6),
        (3, 3, 6, 7),
        (3, 3, 7, 7),
        (4, 4, 5, 8),
        (4, 4, 2, 8),
        (5, 5, 8, 9),
        (5, 5, 1, 9);

    /* -----------------------------------------------------------------
       10) QUESTION (34 Technical Questions across all 8 Courses)
       ----------------------------------------------------------------- */
    SET IDENTITY_INSERT dbo.Question ON;
    INSERT INTO dbo.Question (QuestionID, QuestionText, QuestionType, Points, CourseID) VALUES
        ( 1, N'Which T-SQL window function assigns sequential integers without gaps when ties occur?', N'MCQ', 10, 1),
        ( 2, N'Which virtual tables are available inside an AFTER UPDATE trigger in SQL Server?', N'MCQ', 10, 1),
        ( 3, N'Which session option MUST be ON when creating or modifying a table with a filtered index?', N'MCQ', 10, 1),
        ( 4, N'What does SCOPE_IDENTITY() return after an INSERT statement?', N'MCQ', 10, 1),
        ( 5, N'Which clause is used with GROUP BY to generate subtotals and a grand total across hierarchy levels?', N'MCQ', 10, 1),
        ( 6, N'A table in SQL Server can have at most one clustered index.', N'TrueFalse', 10, 1),
        ( 7, N'TRUNCATE TABLE activates AFTER DELETE triggers defined on the target table.', N'TrueFalse', 10, 1),
        ( 8, N'THROW inside a CATCH block without parameters re-throws the original exception preserving its line number.', N'TrueFalse', 10, 1),
        ( 9, N'How is a regular binary M:N relationship mapped into a relational database schema?', N'MCQ', 10, 2),
        (10, N'A relation is in Third Normal Form (3NF) if it is in 2NF and has no:', N'MCQ', 10, 2),
        (11, N'How is a weak entity''s primary key formed during relational mapping?', N'MCQ', 10, 2),
        (12, N'Every relation in Boyce-Codd Normal Form (BCNF) is also in Third Normal Form (3NF).', N'TrueFalse', 10, 2),
        (13, N'A foreign key column in SQL Server is never allowed to contain NULL values.', N'TrueFalse', 10, 2),
        (14, N'Which Slowly Changing Dimension (SCD) type preserves full history by inserting a new row with start/end dates?', N'MCQ', 10, 3),
        (15, N'In a Star Schema data warehouse, numeric measurements like Revenue and Quantity reside primarily in:', N'MCQ', 10, 3),
        (16, N'In SSIS, a Lookup transformation can be configured to redirect unmatched rows to a No Match output.', N'TrueFalse', 10, 3),
        (17, N'Dimension tables in a pure Star Schema are fully normalized into 3NF hierarchies.', N'TrueFalse', 10, 3),
        (18, N'Which DAX function evaluates an expression in a modified filter context?', N'MCQ', 10, 4),
        (19, N'What is the primary difference between a Calculated Column and a Measure in Power BI?', N'MCQ', 10, 4),
        (20, N'Which DAX function activates an inactive relationship for the duration of a single calculation?', N'MCQ', 10, 4),
        (21, N'Power BI Time Intelligence functions require a dedicated, contiguous Date table for accurate results.', N'TrueFalse', 10, 4),
        (22, N'SUMX() is an iterator function that evaluates an expression row by row over a specified table.', N'TrueFalse', 10, 4),
        (23, N'Which Pandas DataFrame indexer selects rows and columns strictly by integer position?', N'MCQ', 10, 5),
        (24, N'Which built-in Python data structure is mutable, ordered (Python 3.7+), and maps unique keys to values?', N'MCQ', 10, 5),
        (25, N'Python tuples are immutable once created.', N'TrueFalse', 10, 5),
        (26, N'In Python, a list can be used directly as a dictionary key.', N'TrueFalse', 10, 5),
        (27, N'Which C# keyword allows a derived class to override a method defined in its base class?', N'MCQ', 10, 6),
        (28, N'Which LINQ method projects each element of a sequence into a new form?', N'MCQ', 10, 6),
        (29, N'A class in C# can implement multiple interfaces simultaneously.', N'TrueFalse', 10, 6),
        (30, N'Which Dependency Injection lifetime in ASP.NET Core creates one instance per HTTP request?', N'MCQ', 10, 7),
        (31, N'AsNoTracking() in Entity Framework Core improves read-only query performance by skipping change tracking.', N'TrueFalse', 10, 7),
        (32, N'Which black-box test design technique focuses on testing values at the edges of input equivalence partitions?', N'MCQ', 10, 8),
        (33, N'Which HTTP status code indicates that a POST request successfully created a new resource?', N'MCQ', 10, 8),
        (34, N'Regression testing verifies that recent code changes have not adversely affected existing working features.', N'TrueFalse', 10, 8);
    SET IDENTITY_INSERT dbo.Question OFF;

    /* -----------------------------------------------------------------
       11) CHOICE (108 Choices - 4 per MCQ, 2 per TrueFalse)
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Choice (QuestionID, ChoiceNo, ChoiceText, IsCorrect) VALUES
        ( 1, 1, N'RANK()', 0),
        ( 1, 2, N'DENSE_RANK()', 1),
        ( 1, 3, N'ROW_NUMBER()', 0),
        ( 1, 4, N'NTILE()', 0),
        ( 2, 1, N'updated and old', 0),
        ( 2, 2, N'new and prior', 0),
        ( 2, 3, N'inserted and deleted', 1),
        ( 2, 4, N'before and after', 0),
        ( 3, 1, N'NOCOUNT', 0),
        ( 3, 2, N'IMPLICIT_TRANSACTIONS', 0),
        ( 3, 3, N'QUOTED_IDENTIFIER', 1),
        ( 3, 4, N'XACT_ABORT', 0),
        ( 4, 1, N'The last identity value generated in any session and any scope', 0),
        ( 4, 2, N'The last identity value generated in the current session and current scope', 1),
        ( 4, 3, N'The next identity value reserved for a table', 0),
        ( 4, 4, N'Always 1 if an AFTER INSERT trigger exists', 0),
        ( 5, 1, N'PIVOT', 0),
        ( 5, 2, N'CROSS APPLY', 0),
        ( 5, 3, N'ROLLUP', 1),
        ( 5, 4, N'INTERSECT', 0),
        ( 6, 1, N'True', 1),
        ( 6, 2, N'False', 0),
        ( 7, 1, N'True', 0),
        ( 7, 2, N'False', 1),
        ( 8, 1, N'True', 1),
        ( 8, 2, N'False', 0),
        ( 9, 1, N'By adding a nullable foreign key to either table', 0),
        ( 9, 2, N'By merging both entities into one table', 0),
        ( 9, 3, N'By creating a junction table whose primary key combines the foreign keys of both entities', 1),
        ( 9, 4, N'By creating a filtered index on the parent entity', 0),
        (10, 1, N'Composite primary keys', 0),
        (10, 2, N'Transitive dependencies of non-key attributes on the primary key', 1),
        (10, 3, N'Foreign key constraints', 0),
        (10, 4, N'Candidate keys', 0),
        (11, 1, N'Using only its partial key', 0),
        (11, 2, N'Combining the owner entity primary key with the weak entity partial key', 1),
        (11, 3, N'Using a nullable surrogate key', 0),
        (11, 4, N'Copying all non-key attributes of the owner entity', 0),
        (12, 1, N'True', 1),
        (12, 2, N'False', 0),
        (13, 1, N'True', 0),
        (13, 2, N'False', 1),
        (14, 1, N'SCD Type 0', 0),
        (14, 2, N'SCD Type 1', 0),
        (14, 3, N'SCD Type 2', 1),
        (14, 4, N'SCD Type 3', 0),
        (15, 1, N'Fact tables', 1),
        (15, 2, N'Staging logs', 0),
        (15, 3, N'Conformed dimension attributes', 0),
        (15, 4, N'Lookup cache files', 0),
        (16, 1, N'True', 1),
        (16, 2, N'False', 0),
        (17, 1, N'True', 0),
        (17, 2, N'False', 1),
        (18, 1, N'RELATED()', 0),
        (18, 2, N'CALCULATE()', 1),
        (18, 3, N'EARLIER()', 0),
        (18, 4, N'SUM()', 0),
        (19, 1, N'Calculated columns are stored in memory per row at refresh; measures compute dynamically at query time', 1),
        (19, 2, N'Measures increase file size more than calculated columns', 0),
        (19, 3, N'Calculated columns cannot reference columns in the same table', 0),
        (19, 4, N'Measures can only use SUM and COUNT', 0),
        (20, 1, N'CROSSFILTER()', 0),
        (20, 2, N'USERELATIONSHIP()', 1),
        (20, 3, N'TREATAS()', 0),
        (20, 4, N'ALLEXCEPT()', 0),
        (21, 1, N'True', 1),
        (21, 2, N'False', 0),
        (22, 1, N'True', 1),
        (22, 2, N'False', 0),
        (23, 1, N'.loc[]', 0),
        (23, 2, N'.iloc[]', 1),
        (23, 3, N'.at[]', 0),
        (23, 4, N'.query()', 0),
        (24, 1, N'tuple', 0),
        (24, 2, N'set', 0),
        (24, 3, N'dict', 1),
        (24, 4, N'frozenset', 0),
        (25, 1, N'True', 1),
        (25, 2, N'False', 0),
        (26, 1, N'True', 0),
        (26, 2, N'False', 1),
        (27, 1, N'sealed', 0),
        (27, 2, N'static', 0),
        (27, 3, N'virtual', 1),
        (27, 4, N'readonly', 0),
        (28, 1, N'Where()', 0),
        (28, 2, N'Select()', 1),
        (28, 3, N'GroupBy()', 0),
        (28, 4, N'FirstOrDefault()', 0),
        (29, 1, N'True', 1),
        (29, 2, N'False', 0),
        (30, 1, N'Transient', 0),
        (30, 2, N'Scoped', 1),
        (30, 3, N'Singleton', 0),
        (30, 4, N'Static', 0),
        (31, 1, N'True', 1),
        (31, 2, N'False', 0),
        (32, 1, N'White-box statement coverage', 0),
        (32, 2, N'Boundary Value Analysis (BVA)', 1),
        (32, 3, N'Mutation testing', 0),
        (32, 4, N'Cyclomatic complexity', 0),
        (33, 1, N'200 OK', 0),
        (33, 2, N'201 Created', 1),
        (33, 3, N'204 No Content', 0),
        (33, 4, N'304 Not Modified', 0),
        (34, 1, N'True', 1),
        (34, 2, N'False', 0);

    /* -----------------------------------------------------------------
       12) EXAM (8 Exams: Past Normal, Corrective, Live Open, Future)
           Dates anchored to server SYSDATETIME() so windows always match
       ----------------------------------------------------------------- */
    DECLARE @Now      DATETIME2(0) = CAST(SYSDATETIME() AS DATETIME2(0));
    DECLARE @BaseDate DATETIME2(0) = CAST(CAST(@Now AS DATE) AS DATETIME2(0));

    SET IDENTITY_INSERT dbo.Exam ON;
    INSERT INTO dbo.Exam (ExamID, Start_Date, End_Date, Duration, ExamType, CourseID, InstructorID) VALUES
        (1, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)), DATEADD(HOUR, 12, DATEADD(DAY, -14, @BaseDate)), 60, N'Normal', 1, 1), -- Past Normal Exam - Advanced SQL Server
        (2, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)), DATEADD(HOUR, 12, DATEADD(DAY, -10, @BaseDate)), 60, N'Normal', 2, 2), -- Past Normal Exam - Database Design
        (3, DATEADD(HOUR, 13, DATEADD(DAY, -9,  @BaseDate)), DATEADD(HOUR, 15, DATEADD(DAY, -9,  @BaseDate)), 60, N'Normal', 5, 5), -- Past Normal Exam - Python for Data & Backend
        (4, DATEADD(HOUR, 10, DATEADD(DAY, -8,  @BaseDate)), DATEADD(HOUR, 12, DATEADD(DAY, -8,  @BaseDate)), 45, N'Normal', 6, 6), -- Past Normal Exam - C# & OOP
        (5, DATEADD(HOUR, 11, DATEADD(DAY, -6,  @BaseDate)), DATEADD(HOUR, 13, DATEADD(DAY, -6,  @BaseDate)), 45, N'Normal', 8, 9), -- Past Normal Exam - Software Testing & API Automation
        (6, DATEADD(HOUR, 10, DATEADD(DAY, -3,  @BaseDate)), DATEADD(HOUR, 12, DATEADD(DAY, -3,  @BaseDate)), 60, N'Corrective', 1, 3), -- Past Corrective Exam - Advanced SQL Server
        (7, DATEADD(MINUTE, -30, @Now), DATEADD(HOUR, 23, @Now), 60, N'Normal', 4, 2), -- Currently Open Live Exam - Power BI & DAX
        (8, DATEADD(HOUR, 10, DATEADD(DAY, 7,   @BaseDate)), DATEADD(HOUR, 12, DATEADD(DAY, 7,   @BaseDate)), 60, N'Normal', 3, 1); -- Upcoming Scheduled Exam - Data Warehousing & ETL
    SET IDENTITY_INSERT dbo.Exam OFF;

    /* -----------------------------------------------------------------
       13) EXAM_QUESTION (34 Exam-Question Mappings)
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Exam_Question (ExamID, QuestionID, CourseID, QuestionNo) VALUES
        (1,  1, 1, 1),
        (1,  2, 1, 2),
        (1,  3, 1, 3),
        (1,  6, 1, 4),
        (1,  7, 1, 5),
        (2,  9, 2, 1),
        (2, 10, 2, 2),
        (2, 11, 2, 3),
        (2, 12, 2, 4),
        (2, 13, 2, 5),
        (3, 23, 5, 1),
        (3, 24, 5, 2),
        (3, 25, 5, 3),
        (3, 26, 5, 4),
        (4, 27, 6, 1),
        (4, 28, 6, 2),
        (4, 29, 6, 3),
        (5, 32, 8, 1),
        (5, 33, 8, 2),
        (5, 34, 8, 3),
        (6,  4, 1, 1),
        (6,  5, 1, 2),
        (6,  8, 1, 3),
        (6,  1, 1, 4),
        (6,  6, 1, 5),
        (7, 18, 4, 1),
        (7, 19, 4, 2),
        (7, 20, 4, 3),
        (7, 21, 4, 4),
        (7, 22, 4, 5),
        (8, 14, 3, 1),
        (8, 15, 3, 2),
        (8, 16, 3, 3),
        (8, 17, 3, 4);

    /* -----------------------------------------------------------------
       14) EXAM_BRANCH_TRACK (18 Assigned Exam Offers)
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Exam_Branch_Track (ExamID, BranchID, TrackID) VALUES
        (1, 1, 1),
        (1, 2, 1),
        (1, 3, 1),
        (2, 1, 1),
        (2, 2, 1),
        (2, 3, 1),
        (3, 2, 2),
        (3, 4, 4),
        (4, 1, 3),
        (4, 3, 3),
        (5, 5, 5),
        (6, 1, 1),
        (6, 2, 1),
        (7, 1, 1),
        (7, 2, 1),
        (7, 3, 1),
        (8, 1, 1),
        (8, 2, 2);

    /* -----------------------------------------------------------------
       15) STUDENT_EXAM (62 Exam Attempts - inserted open first)
           Validated live by trg_StudentExam_Validate
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Student_Exam (StudentID, ExamID, BranchID, TrackID, Grade, StartTime, SubmitTime) VALUES
        ( 1, 1, 1, 1, NULL, DATEADD(MINUTE, 3, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 2, 1, 1, 1, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 3, 1, 1, 1, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 4, 1, 1, 1, NULL, DATEADD(MINUTE, 6, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 5, 1, 1, 1, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 6, 1, 1, 1, NULL, DATEADD(MINUTE, 8, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 7, 1, 1, 1, NULL, DATEADD(MINUTE, 9, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 8, 1, 2, 1, NULL, DATEADD(MINUTE, 10, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 9, 1, 2, 1, NULL, DATEADD(MINUTE, 11, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (10, 1, 2, 1, NULL, DATEADD(MINUTE, 2, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (11, 1, 2, 1, NULL, DATEADD(MINUTE, 3, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (12, 1, 2, 1, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (13, 1, 2, 1, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (14, 1, 2, 1, NULL, DATEADD(MINUTE, 6, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (15, 1, 2, 1, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (16, 1, 3, 1, NULL, DATEADD(MINUTE, 8, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (17, 1, 3, 1, NULL, DATEADD(MINUTE, 9, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (18, 1, 3, 1, NULL, DATEADD(MINUTE, 10, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (19, 1, 3, 1, NULL, DATEADD(MINUTE, 11, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (20, 1, 3, 1, NULL, DATEADD(MINUTE, 2, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (21, 1, 3, 1, NULL, DATEADD(MINUTE, 3, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        (22, 1, 3, 1, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate))), NULL),
        ( 1, 2, 1, 1, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 2, 2, 1, 1, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 3, 2, 1, 1, NULL, DATEADD(MINUTE, 6, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 4, 2, 1, 1, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 5, 2, 1, 1, NULL, DATEADD(MINUTE, 8, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 6, 2, 1, 1, NULL, DATEADD(MINUTE, 9, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 7, 2, 1, 1, NULL, DATEADD(MINUTE, 10, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 8, 2, 2, 1, NULL, DATEADD(MINUTE, 3, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        ( 9, 2, 2, 1, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        (10, 2, 2, 1, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        (11, 2, 2, 1, NULL, DATEADD(MINUTE, 6, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        (12, 2, 2, 1, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        (13, 2, 2, 1, NULL, DATEADD(MINUTE, 8, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        (14, 2, 2, 1, NULL, DATEADD(MINUTE, 9, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        (15, 2, 2, 1, NULL, DATEADD(MINUTE, 10, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate))), NULL),
        (23, 3, 2, 2, NULL, DATEADD(MINUTE, 6, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (24, 3, 2, 2, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (25, 3, 2, 2, NULL, DATEADD(MINUTE, 8, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (26, 3, 2, 2, NULL, DATEADD(MINUTE, 9, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (27, 3, 2, 2, NULL, DATEADD(MINUTE, 10, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (28, 3, 2, 2, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (38, 3, 4, 4, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (39, 3, 4, 4, NULL, DATEADD(MINUTE, 8, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (40, 3, 4, 4, NULL, DATEADD(MINUTE, 9, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate))), NULL),
        (29, 4, 1, 3, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (30, 4, 1, 3, NULL, DATEADD(MINUTE, 2, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (31, 4, 1, 3, NULL, DATEADD(MINUTE, 3, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (32, 4, 1, 3, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (33, 4, 1, 3, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (34, 4, 3, 3, NULL, DATEADD(MINUTE, 6, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (35, 4, 3, 3, NULL, DATEADD(MINUTE, 7, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (36, 4, 3, 3, NULL, DATEADD(MINUTE, 2, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (37, 4, 3, 3, NULL, DATEADD(MINUTE, 3, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate))), NULL),
        (41, 5, 5, 5, NULL, DATEADD(MINUTE, 4, DATEADD(HOUR, 11, DATEADD(DAY, -6, @BaseDate))), NULL),
        (42, 5, 5, 5, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 11, DATEADD(DAY, -6, @BaseDate))), NULL),
        (43, 5, 5, 5, NULL, DATEADD(MINUTE, 6, DATEADD(HOUR, 11, DATEADD(DAY, -6, @BaseDate))), NULL),
        ( 7, 6, 1, 1, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 10, DATEADD(DAY, -3, @BaseDate))), NULL),
        (15, 6, 2, 1, NULL, DATEADD(MINUTE, 5, DATEADD(HOUR, 10, DATEADD(DAY, -3, @BaseDate))), NULL),
        (16, 7, 3, 1, NULL, DATEADD(MINUTE, -10, @Now), NULL),
        (17, 7, 3, 1, NULL, DATEADD(MINUTE, -10, @Now), NULL);

    /* -----------------------------------------------------------------
       16) STUDENT_ANSWER (273 Recorded Student Answers)
       ----------------------------------------------------------------- */
    INSERT INTO dbo.Student_Answer (StudentID, ExamID, QuestionID, ChoiceNo) VALUES
        ( 1, 1,  1, 2),
        ( 1, 1,  2, 3),
        ( 1, 1,  3, 3),
        ( 1, 1,  6, 1),
        ( 1, 1,  7, 2),
        ( 2, 1,  1, 2),
        ( 2, 1,  2, 3),
        ( 2, 1,  3, 3),
        ( 2, 1,  6, 1),
        ( 2, 1,  7, 2),
        ( 3, 1,  1, 2),
        ( 3, 1,  2, 3),
        ( 3, 1,  3, 3),
        ( 3, 1,  6, 2),
        ( 3, 1,  7, 1),
        ( 4, 1,  1, 2),
        ( 4, 1,  2, 3),
        ( 4, 1,  3, 3),
        ( 4, 1,  6, 1),
        ( 4, 1,  7, 1),
        ( 5, 1,  1, 2),
        ( 5, 1,  2, 3),
        ( 5, 1,  3, 3),
        ( 5, 1,  6, 2),
        ( 5, 1,  7, 1),
        ( 6, 1,  1, 2),
        ( 6, 1,  2, 3),
        ( 6, 1,  3, 3),
        ( 6, 1,  6, 1),
        ( 6, 1,  7, 1),
        ( 7, 1,  1, 2),
        ( 7, 1,  2, 3),
        ( 7, 1,  3, 1),
        ( 7, 1,  6, 2),
        ( 7, 1,  7, 1),
        ( 8, 1,  1, 2),
        ( 8, 1,  2, 3),
        ( 8, 1,  3, 3),
        ( 8, 1,  6, 1),
        ( 8, 1,  7, 2),
        ( 9, 1,  1, 2),
        ( 9, 1,  2, 3),
        ( 9, 1,  3, 3),
        ( 9, 1,  6, 2),
        ( 9, 1,  7, 1),
        (10, 1,  1, 2),
        (10, 1,  2, 3),
        (10, 1,  3, 3),
        (10, 1,  6, 1),
        (10, 1,  7, 1),
        (11, 1,  1, 2),
        (11, 1,  2, 3),
        (11, 1,  3, 3),
        (11, 1,  6, 2),
        (11, 1,  7, 1),
        (12, 1,  1, 2),
        (12, 1,  2, 3),
        (12, 1,  3, 3),
        (12, 1,  6, 1),
        (12, 1,  7, 1),
        (13, 1,  1, 2),
        (13, 1,  2, 3),
        (13, 1,  3, 3),
        (13, 1,  6, 1),
        (13, 1,  7, 2),
        (14, 1,  1, 2),
        (14, 1,  2, 3),
        (14, 1,  3, 3),
        (14, 1,  6, 1),
        (14, 1,  7, 1),
        (15, 1,  1, 2),
        (15, 1,  2, 3),
        (15, 1,  3, 1),
        (15, 1,  6, 2),
        (15, 1,  7, 1),
        (16, 1,  1, 2),
        (16, 1,  2, 3),
        (16, 1,  3, 3),
        (16, 1,  6, 1),
        (16, 1,  7, 2),
        (17, 1,  1, 2),
        (17, 1,  2, 3),
        (17, 1,  3, 3),
        (17, 1,  6, 1),
        (17, 1,  7, 2),
        (18, 1,  1, 2),
        (18, 1,  2, 3),
        (18, 1,  3, 3),
        (18, 1,  6, 1),
        (18, 1,  7, 2),
        (19, 1,  1, 2),
        (19, 1,  2, 3),
        (19, 1,  3, 3),
        (19, 1,  6, 2),
        (19, 1,  7, 1),
        (20, 1,  1, 2),
        (20, 1,  2, 3),
        (20, 1,  3, 3),
        (20, 1,  6, 1),
        (20, 1,  7, 2),
        (21, 1,  1, 2),
        (21, 1,  2, 3),
        (21, 1,  3, 3),
        (21, 1,  6, 2),
        (21, 1,  7, 1),
        (22, 1,  1, 2),
        (22, 1,  2, 3),
        (22, 1,  3, 3),
        (22, 1,  6, 1),
        (22, 1,  7, 1),
        ( 1, 2,  9, 3),
        ( 1, 2, 10, 2),
        ( 1, 2, 11, 2),
        ( 1, 2, 12, 1),
        ( 1, 2, 13, 1),
        ( 2, 2,  9, 3),
        ( 2, 2, 10, 2),
        ( 2, 2, 11, 2),
        ( 2, 2, 12, 1),
        ( 2, 2, 13, 1),
        ( 3, 2,  9, 3),
        ( 3, 2, 10, 2),
        ( 3, 2, 11, 2),
        ( 3, 2, 12, 1),
        ( 3, 2, 13, 2),
        ( 4, 2,  9, 3),
        ( 4, 2, 10, 2),
        ( 4, 2, 11, 2),
        ( 4, 2, 12, 1),
        ( 4, 2, 13, 1),
        ( 5, 2,  9, 3),
        ( 5, 2, 10, 2),
        ( 5, 2, 11, 2),
        ( 5, 2, 12, 1),
        ( 5, 2, 13, 1),
        ( 6, 2,  9, 3),
        ( 6, 2, 10, 2),
        ( 6, 2, 11, 2),
        ( 6, 2, 12, 1),
        ( 6, 2, 13, 2),
        ( 7, 2,  9, 3),
        ( 7, 2, 10, 2),
        ( 7, 2, 11, 2),
        ( 7, 2, 12, 1),
        ( 7, 2, 13, 1),
        ( 8, 2,  9, 3),
        ( 8, 2, 10, 2),
        ( 8, 2, 11, 2),
        ( 8, 2, 12, 1),
        ( 8, 2, 13, 1),
        ( 9, 2,  9, 3),
        ( 9, 2, 10, 2),
        ( 9, 2, 11, 2),
        ( 9, 2, 12, 1),
        ( 9, 2, 13, 2),
        (10, 2,  9, 3),
        (10, 2, 10, 2),
        (10, 2, 11, 2),
        (10, 2, 12, 1),
        (10, 2, 13, 1),
        (11, 2,  9, 3),
        (11, 2, 10, 2),
        (11, 2, 11, 2),
        (11, 2, 12, 1),
        (11, 2, 13, 1),
        (12, 2,  9, 3),
        (12, 2, 10, 2),
        (12, 2, 11, 2),
        (12, 2, 12, 1),
        (12, 2, 13, 2),
        (13, 2,  9, 3),
        (13, 2, 10, 2),
        (13, 2, 11, 2),
        (13, 2, 12, 1),
        (13, 2, 13, 1),
        (14, 2,  9, 3),
        (14, 2, 10, 2),
        (14, 2, 11, 2),
        (14, 2, 12, 1),
        (14, 2, 13, 1),
        (15, 2,  9, 3),
        (15, 2, 10, 2),
        (15, 2, 11, 2),
        (15, 2, 12, 1),
        (15, 2, 13, 2),
        (23, 3, 23, 2),
        (23, 3, 24, 3),
        (23, 3, 25, 1),
        (23, 3, 26, 2),
        (24, 3, 23, 2),
        (24, 3, 24, 3),
        (24, 3, 25, 1),
        (24, 3, 26, 1),
        (25, 3, 23, 2),
        (25, 3, 24, 3),
        (25, 3, 25, 1),
        (25, 3, 26, 1),
        (26, 3, 23, 2),
        (26, 3, 24, 3),
        (26, 3, 25, 1),
        (26, 3, 26, 2),
        (27, 3, 23, 2),
        (27, 3, 24, 3),
        (27, 3, 25, 1),
        (27, 3, 26, 1),
        (28, 3, 23, 2),
        (28, 3, 24, 3),
        (28, 3, 25, 1),
        (28, 3, 26, 2),
        (38, 3, 23, 2),
        (38, 3, 24, 3),
        (38, 3, 25, 1),
        (38, 3, 26, 2),
        (39, 3, 23, 2),
        (39, 3, 24, 3),
        (39, 3, 25, 1),
        (39, 3, 26, 1),
        (40, 3, 23, 2),
        (40, 3, 24, 3),
        (40, 3, 25, 1),
        (40, 3, 26, 1),
        (29, 4, 27, 3),
        (29, 4, 28, 2),
        (29, 4, 29, 1),
        (30, 4, 27, 3),
        (30, 4, 28, 2),
        (30, 4, 29, 2),
        (31, 4, 27, 3),
        (31, 4, 28, 2),
        (31, 4, 29, 1),
        (32, 4, 27, 3),
        (32, 4, 28, 2),
        (32, 4, 29, 2),
        (33, 4, 27, 3),
        (33, 4, 28, 2),
        (33, 4, 29, 1),
        (34, 4, 27, 3),
        (34, 4, 28, 2),
        (34, 4, 29, 2),
        (35, 4, 27, 3),
        (35, 4, 28, 2),
        (35, 4, 29, 1),
        (36, 4, 27, 3),
        (36, 4, 28, 2),
        (36, 4, 29, 2),
        (37, 4, 27, 3),
        (37, 4, 28, 2),
        (37, 4, 29, 1),
        (41, 5, 32, 2),
        (41, 5, 33, 2),
        (41, 5, 34, 1),
        (42, 5, 32, 2),
        (42, 5, 33, 2),
        (42, 5, 34, 2),
        (43, 5, 32, 2),
        (43, 5, 33, 2),
        (43, 5, 34, 1),
        ( 7, 6,  4, 2),
        ( 7, 6,  5, 3),
        ( 7, 6,  8, 1),
        ( 7, 6,  1, 2),
        ( 7, 6,  6, 2),
        (15, 6,  4, 2),
        (15, 6,  5, 3),
        (15, 6,  8, 1),
        (15, 6,  1, 2),
        (15, 6,  6, 1),
        (16, 7, 18, 2),
        (16, 7, 19, 1),
        (16, 7, 20, 2),
        (17, 7, 18, 2),
        (17, 7, 19, 1),
        (17, 7, 20, 2);

    /* -----------------------------------------------------------------
       17) SUBMIT COMPLETED ATTEMPTS -> Auto-fires trg_StudentExam_CalcGrade
           (Leaves Exam 7 attempts for Students 16 & 17 open/in-progress!)
       ----------------------------------------------------------------- */
    UPDATE se
    SET    se.SubmitTime = v.SubmitTime
    FROM   dbo.Student_Exam se
    JOIN   (VALUES
        ( 1, 1, DATEADD(MINUTE, 42, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 2, 1, DATEADD(MINUTE, 44, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 3, 1, DATEADD(MINUTE, 46, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 4, 1, DATEADD(MINUTE, 48, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 5, 1, DATEADD(MINUTE, 50, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 6, 1, DATEADD(MINUTE, 52, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 7, 1, DATEADD(MINUTE, 54, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 8, 1, DATEADD(MINUTE, 56, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 9, 1, DATEADD(MINUTE, 58, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (10, 1, DATEADD(MINUTE, 50, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (11, 1, DATEADD(MINUTE, 52, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (12, 1, DATEADD(MINUTE, 54, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (13, 1, DATEADD(MINUTE, 56, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (14, 1, DATEADD(MINUTE, 58, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (15, 1, DATEADD(MINUTE, 45, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (16, 1, DATEADD(MINUTE, 47, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (17, 1, DATEADD(MINUTE, 49, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (18, 1, DATEADD(MINUTE, 51, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (19, 1, DATEADD(MINUTE, 53, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (20, 1, DATEADD(MINUTE, 45, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (21, 1, DATEADD(MINUTE, 47, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        (22, 1, DATEADD(MINUTE, 49, DATEADD(HOUR, 10, DATEADD(DAY, -14, @BaseDate)))),
        ( 1, 2, DATEADD(MINUTE, 45, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 2, 2, DATEADD(MINUTE, 47, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 3, 2, DATEADD(MINUTE, 49, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 4, 2, DATEADD(MINUTE, 51, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 5, 2, DATEADD(MINUTE, 53, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 6, 2, DATEADD(MINUTE, 55, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 7, 2, DATEADD(MINUTE, 57, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 8, 2, DATEADD(MINUTE, 51, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        ( 9, 2, DATEADD(MINUTE, 53, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        (10, 2, DATEADD(MINUTE, 55, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        (11, 2, DATEADD(MINUTE, 57, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        (12, 2, DATEADD(MINUTE, 59, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        (13, 2, DATEADD(MINUTE, 61, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        (14, 2, DATEADD(MINUTE, 49, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        (15, 2, DATEADD(MINUTE, 51, DATEADD(HOUR, 10, DATEADD(DAY, -10, @BaseDate)))),
        (23, 3, DATEADD(MINUTE, 49, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (24, 3, DATEADD(MINUTE, 51, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (25, 3, DATEADD(MINUTE, 53, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (26, 3, DATEADD(MINUTE, 55, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (27, 3, DATEADD(MINUTE, 57, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (28, 3, DATEADD(MINUTE, 52, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (38, 3, DATEADD(MINUTE, 50, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (39, 3, DATEADD(MINUTE, 52, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (40, 3, DATEADD(MINUTE, 54, DATEADD(HOUR, 13, DATEADD(DAY, -9, @BaseDate)))),
        (29, 4, DATEADD(MINUTE, 40, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (30, 4, DATEADD(MINUTE, 36, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (31, 4, DATEADD(MINUTE, 38, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (32, 4, DATEADD(MINUTE, 40, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (33, 4, DATEADD(MINUTE, 42, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (34, 4, DATEADD(MINUTE, 44, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (35, 4, DATEADD(MINUTE, 46, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (36, 4, DATEADD(MINUTE, 30, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (37, 4, DATEADD(MINUTE, 32, DATEADD(HOUR, 10, DATEADD(DAY, -8, @BaseDate)))),
        (41, 5, DATEADD(MINUTE, 35, DATEADD(HOUR, 11, DATEADD(DAY, -6, @BaseDate)))),
        (42, 5, DATEADD(MINUTE, 37, DATEADD(HOUR, 11, DATEADD(DAY, -6, @BaseDate)))),
        (43, 5, DATEADD(MINUTE, 39, DATEADD(HOUR, 11, DATEADD(DAY, -6, @BaseDate)))),
        ( 7, 6, DATEADD(MINUTE, 47, DATEADD(HOUR, 10, DATEADD(DAY, -3, @BaseDate)))),
        (15, 6, DATEADD(MINUTE, 47, DATEADD(HOUR, 10, DATEADD(DAY, -3, @BaseDate))))
    ) AS v(StudentID, ExamID, SubmitTime)
      ON v.StudentID = se.StudentID AND v.ExamID = se.ExamID;

    /* Fallback: if trg_StudentExam_CalcGrade was not created yet, compute Grade directly */
    IF OBJECT_ID(N'dbo.trg_StudentExam_CalcGrade', N'TR') IS NULL
    BEGIN
        UPDATE se
        SET    se.Grade = ISNULL((
                   SELECT SUM(q.Points)
                   FROM   dbo.Student_Answer sa
                   JOIN   dbo.Choice   c ON c.QuestionID = sa.QuestionID
                                        AND c.ChoiceNo   = sa.ChoiceNo
                                        AND c.IsCorrect  = 1
                   JOIN   dbo.Question q ON q.QuestionID = sa.QuestionID
                   WHERE  sa.StudentID = se.StudentID
                     AND  sa.ExamID    = se.ExamID
               ), 0)
        FROM   dbo.Student_Exam se
        WHERE  se.SubmitTime IS NOT NULL;
    END

    /* -----------------------------------------------------------------
       18) Re-enable ALL triggers on ALL tables
       ----------------------------------------------------------------- */
    ALTER TABLE dbo.Exam           ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Exam_Question  ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Student_Answer ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Student_Exam   ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Choice         ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Question       ENABLE TRIGGER ALL;

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    /* Safety: ensure triggers are enabled even if rolled back */
    ALTER TABLE dbo.Exam           ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Exam_Question  ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Student_Answer ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Student_Exam   ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Choice         ENABLE TRIGGER ALL;
    ALTER TABLE dbo.Question       ENABLE TRIGGER ALL;

    THROW;
END CATCH;
GO
