-- Progressly DBMS Project - Phase 3
-- MySQL 8.0
-- Source: Phase 3 report, SQL Implementation section.
-- This script creates the 13-table normalized schema.
-- Run in a test schema or back up existing data before executing.
CREATE DATABASE IF NOT EXISTS progressly_db;
USE progressly_db;

CREATE TABLE `USER` (
 User_ID INT AUTO_INCREMENT PRIMARY KEY,
 Full_Name VARCHAR(120) NOT NULL,
 Username VARCHAR(50) NOT NULL UNIQUE,
 Email VARCHAR(254) NOT NULL UNIQUE,
 Password_Hash VARCHAR(255) NOT NULL,
 Date_Joined DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 Profile_Picture VARCHAR(500),
 Bio TEXT,
 Career_Interest VARCHAR(150),
 Location_City VARCHAR(80),
 Location_State VARCHAR(80),
 Location_Country VARCHAR(80)
);

CREATE TABLE EDUCATION (
 Education_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Institution_Name VARCHAR(180) NOT NULL,
 Degree VARCHAR(120) NOT NULL,
 Field_of_Study VARCHAR(120),
 Start_Date DATE NOT NULL,
 End_Date DATE,
 Grade VARCHAR(30),
 CONSTRAINT fk_education_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT chk_education_dates CHECK (End_Date IS NULL OR End_Date >= Start_Date)
);

CREATE TABLE SKILL (
 Skill_ID INT AUTO_INCREMENT PRIMARY KEY,
 Skill_Name VARCHAR(100) NOT NULL UNIQUE,
 Skill_Category VARCHAR(80),
 Description TEXT
);

CREATE TABLE USER_SKILL (
 User_Skill_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Skill_ID INT NOT NULL,
 Skill_Level ENUM('Beginner','Intermediate','Advanced') NOT NULL,
 Skill_Status VARCHAR(50) NOT NULL,
 Added_Date DATE NOT NULL,
 CONSTRAINT fk_userskill_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT fk_userskill_skill FOREIGN KEY (Skill_ID)
   REFERENCES SKILL(Skill_ID) ON DELETE RESTRICT,
 CONSTRAINT uq_user_skill UNIQUE (User_ID, Skill_ID)
);

CREATE TABLE GOAL (
 Goal_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Goal_Title VARCHAR(180) NOT NULL,
 Description TEXT,
 Start_Date DATE NOT NULL,
 Target_Date DATE NOT NULL,
 Progress_Percentage DECIMAL(5,2) NOT NULL DEFAULT 0.00,
 Status ENUM('Planned','In Progress','Completed','Cancelled') NOT NULL,
 Priority ENUM('Low','Medium','High') NOT NULL,
 CONSTRAINT fk_goal_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT chk_goal_dates CHECK (Target_Date >= Start_Date),
 CONSTRAINT chk_goal_progress CHECK (Progress_Percentage BETWEEN 0 AND 100),
 CONSTRAINT chk_goal_completed CHECK (Status <> 'Completed' OR Progress_Percentage = 100)
);

CREATE TABLE JOURNAL_ENTRY (
 Journal_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Title VARCHAR(180) NOT NULL,
 Description TEXT NOT NULL,
 Entry_Date DATE NOT NULL,
 Mood VARCHAR(40),
 Privacy_Level ENUM('Private','Connections','Public') NOT NULL,
 Image_URL VARCHAR(500),
 Project_Link VARCHAR(500),
 Created_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 Updated_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
 CONSTRAINT fk_journal_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE
);

CREATE TABLE PROJECT (
 Project_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Project_Name VARCHAR(180) NOT NULL,
 Description TEXT,
 Start_Date DATE,
 Completion_Date DATE,
 GitHub_URL VARCHAR(500),
 Live_Demo_URL VARCHAR(500),
 Project_Status ENUM('Planned','In Progress','Completed') NOT NULL,
 CONSTRAINT fk_project_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT chk_project_dates CHECK (
   Start_Date IS NULL OR Completion_Date IS NULL OR Completion_Date >= Start_Date
 ),
 CONSTRAINT chk_completed_project_date CHECK (
   Project_Status <> 'Completed' OR Completion_Date IS NOT NULL
 )
);

CREATE TABLE PROJECT_SKILL (
 Project_Skill_ID INT AUTO_INCREMENT PRIMARY KEY,
 Project_ID INT NOT NULL,
 Skill_ID INT NOT NULL,
 CONSTRAINT fk_projectskill_project FOREIGN KEY (Project_ID)
   REFERENCES PROJECT(Project_ID) ON DELETE CASCADE,
 CONSTRAINT fk_projectskill_skill FOREIGN KEY (Skill_ID)
   REFERENCES SKILL(Skill_ID) ON DELETE RESTRICT,
 CONSTRAINT uq_project_skill UNIQUE (Project_ID, Skill_ID)
);

CREATE TABLE ACHIEVEMENT (
 Achievement_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Achievement_Name VARCHAR(180) NOT NULL,
 Description TEXT,
 Achievement_Type VARCHAR(50) NOT NULL,
 Award_Date DATE,
 Issuing_Organization VARCHAR(180),
 Certificate_URL VARCHAR(500),
 CONSTRAINT fk_achievement_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE
);

CREATE TABLE CONNECTION (
 Connection_ID INT AUTO_INCREMENT PRIMARY KEY,
 Sender_User_ID INT NOT NULL,
 Receiver_User_ID INT NOT NULL,
 Request_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 Response_Date DATETIME,
 Connection_Status ENUM('Pending','Accepted','Rejected') NOT NULL,
 CONSTRAINT fk_connection_sender FOREIGN KEY (Sender_User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT fk_connection_receiver FOREIGN KEY (Receiver_User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT chk_connection_not_self CHECK (Sender_User_ID <> Receiver_User_ID)
);

CREATE TABLE `COMMENT` (
 Comment_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Journal_ID INT NOT NULL,
 Comment_Text TEXT NOT NULL,
 Comment_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 Edited_Date DATETIME,
 CONSTRAINT fk_comment_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT fk_comment_journal FOREIGN KEY (Journal_ID)
   REFERENCES JOURNAL_ENTRY(Journal_ID) ON DELETE CASCADE
);

CREATE TABLE LIKES (
 Like_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Journal_ID INT NOT NULL,
 Like_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT fk_likes_user FOREIGN KEY (User_ID)
   REFERENCES `USER`(User_ID) ON DELETE CASCADE,
 CONSTRAINT fk_likes_journal FOREIGN KEY (Journal_ID)
   REFERENCES JOURNAL_ENTRY(Journal_ID) ON DELETE CASCADE,
 CONSTRAINT uq_user_journal_like UNIQUE (User_ID, Journal_ID)
);

CREATE TABLE NOTIFICATION (
 Notification_ID INT AUTO_INCREMENT PRIMARY KEY,
 User_ID INT NOT NULL,
 Notification_Type VARCHAR(50) NOT NULL,
 Notification_Message TEXT NOT NULL,
 Created_At DATETIME DEFAULT CURRENT_TIMESTAMP,
 Is_Read BOOLEAN DEFAULT FALSE,
 Related_Record_ID INT,
 FOREIGN KEY (User_ID) REFERENCES `USER`(User_ID)
);

-- The Phase 3 report documents CHECK/PK/FK/UNIQUE constraints.
-- No VIEW, explicit INDEX, or transaction demo is added here because
-- those implementations were not verified in the supplied reports.
