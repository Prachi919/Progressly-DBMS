-- Progressly DBMS Project - Phase 4 Stored Programs
-- MySQL 8.0 | Requires the Phase 3 progressly_db schema and 13 tables.
-- Source: Progressly_DBMS_Phase4 report.
USE progressly_db;

-- Supporting audit table
CREATE TABLE IF NOT EXISTS GOAL_AUDIT_LOG (
 Audit_ID INT AUTO_INCREMENT PRIMARY KEY,
 Goal_ID INT NOT NULL,
 Old_Progress DECIMAL(5,2),
 New_Progress DECIMAL(5,2),
 Old_Status VARCHAR(20),
 New_Status VARCHAR(20),
 Changed_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
 CONSTRAINT fk_goal_audit_goal FOREIGN KEY (Goal_ID)
   REFERENCES GOAL(Goal_ID) ON DELETE CASCADE
);

-- Cursor 1: Generate User Goal Report
DROP PROCEDURE IF EXISTS Generate_User_Goal_Report;
DELIMITER //
CREATE PROCEDURE Generate_User_Goal_Report()
BEGIN
 DECLARE v_done INT DEFAULT 0;
 DECLARE v_user_id INT;
 DECLARE v_full_name VARCHAR(120);
 DECLARE v_goal_count INT;
 DECLARE v_avg_progress DECIMAL(5,2);

 DECLARE cur_users CURSOR FOR
   SELECT User_ID, Full_Name FROM `USER` ORDER BY User_ID;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

 DROP TEMPORARY TABLE IF EXISTS tmp_goal_report;
 CREATE TEMPORARY TABLE tmp_goal_report (
   User_ID INT, Full_Name VARCHAR(120),
   Total_Goals INT, Average_Progress DECIMAL(5,2)
 );

 OPEN cur_users;
 read_loop: LOOP
   FETCH cur_users INTO v_user_id, v_full_name;
   IF v_done = 1 THEN LEAVE read_loop; END IF;

   SELECT COUNT(*), COALESCE(AVG(Progress_Percentage), 0)
   INTO v_goal_count, v_avg_progress
   FROM GOAL WHERE User_ID = v_user_id;

   INSERT INTO tmp_goal_report
   VALUES (v_user_id, v_full_name, v_goal_count, v_avg_progress);
 END LOOP;
 CLOSE cur_users;

 SELECT User_ID, Full_Name, Total_Goals, Average_Progress
 FROM tmp_goal_report ORDER BY User_ID;
 DROP TEMPORARY TABLE IF EXISTS tmp_goal_report;
END //
DELIMITER ;

-- Cursor 2: Generate User Skill Report
DROP PROCEDURE IF EXISTS Generate_User_Skill_Report;
DELIMITER //
CREATE PROCEDURE Generate_User_Skill_Report()
BEGIN
 DECLARE v_done INT DEFAULT 0;
 DECLARE v_user_id INT;
 DECLARE v_full_name VARCHAR(120);
 DECLARE v_skill_name VARCHAR(100);
 DECLARE v_skill_level VARCHAR(30);
 DECLARE v_skill_status VARCHAR(50);

 DECLARE cur_skills CURSOR FOR
   SELECT us.User_ID, u.Full_Name, s.Skill_Name,
          us.Skill_Level, us.Skill_Status
   FROM USER_SKILL AS us
   INNER JOIN `USER` AS u ON u.User_ID = us.User_ID
   INNER JOIN SKILL AS s ON s.Skill_ID = us.Skill_ID
   ORDER BY us.User_ID, s.Skill_Name;
 DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;

 DROP TEMPORARY TABLE IF EXISTS tmp_skill_report;
 CREATE TEMPORARY TABLE tmp_skill_report (
   User_ID INT, Full_Name VARCHAR(120), Skill_Name VARCHAR(100),
   Skill_Level VARCHAR(30), Skill_Status VARCHAR(50)
 );

 OPEN cur_skills;
 read_loop: LOOP
   FETCH cur_skills INTO v_user_id, v_full_name, v_skill_name,
                        v_skill_level, v_skill_status;
   IF v_done = 1 THEN LEAVE read_loop; END IF;

   INSERT INTO tmp_skill_report
   VALUES (v_user_id, v_full_name, v_skill_name, v_skill_level, v_skill_status);
 END LOOP;
 CLOSE cur_skills;

 SELECT User_ID, Full_Name, Skill_Name, Skill_Level, Skill_Status
 FROM tmp_skill_report ORDER BY User_ID, Skill_Name;
 DROP TEMPORARY TABLE IF EXISTS tmp_skill_report;
END //
DELIMITER ;

-- Procedure 1: Add New Goal
-- Note: This matches the detailed Phase 4 report's OUT-parameter version.
DROP PROCEDURE IF EXISTS Add_New_Goal;
DELIMITER //
CREATE PROCEDURE Add_New_Goal(
 IN p_user_id INT,
 IN p_goal_title VARCHAR(180),
 IN p_description TEXT,
 IN p_start_date DATE,
 IN p_target_date DATE,
 IN p_priority VARCHAR(10),
 OUT p_new_goal_id INT,
 OUT p_message VARCHAR(255)
)
BEGIN
 DECLARE v_user_exists INT DEFAULT 0;

 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
   SET p_new_goal_id = NULL;
   SET p_message = 'Goal could not be added because a database error occurred.';
   RESIGNAL;
 END;

 SET p_new_goal_id = NULL;
 SET p_message = '';

 IF p_goal_title IS NULL OR TRIM(p_goal_title) = '' THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Goal title cannot be empty';
 END IF;

 IF p_start_date IS NULL OR p_target_date IS NULL OR p_target_date < p_start_date THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Target date must be on or after start date';
 END IF;

 IF p_priority NOT IN ('Low', 'Medium', 'High') THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Priority must be Low, Medium or High';
 END IF;

 SELECT COUNT(*) INTO v_user_exists FROM `USER` WHERE User_ID = p_user_id;
 IF v_user_exists = 0 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'User does not exist';
 END IF;

 INSERT INTO GOAL
   (User_ID, Goal_Title, Description, Start_Date, Target_Date,
    Progress_Percentage, Status, Priority)
 VALUES
   (p_user_id, p_goal_title, p_description, p_start_date,
    p_target_date, 0.00, 'Planned', p_priority);

 SET p_new_goal_id = LAST_INSERT_ID();
 SET p_message = 'Goal added successfully';
END //
DELIMITER ;

-- Procedure 2: Update Goal Progress
DROP PROCEDURE IF EXISTS Update_Goal_Progress;
DELIMITER //
CREATE PROCEDURE Update_Goal_Progress(
 IN p_goal_id INT,
 IN p_new_progress DECIMAL(5,2),
 IN p_new_status VARCHAR(20),
 OUT p_message VARCHAR(255)
)
BEGIN
 DECLARE v_goal_exists INT DEFAULT 0;

 DECLARE EXIT HANDLER FOR SQLEXCEPTION
 BEGIN
   SET p_message = 'Goal progress was not updated because validation or a database error occurred.';
   RESIGNAL;
 END;

 SET p_message = '';

 IF p_new_progress IS NULL OR p_new_progress < 0 OR p_new_progress > 100 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Progress must be between 0 and 100';
 END IF;

 IF p_new_status NOT IN ('Planned', 'In Progress', 'Completed', 'Cancelled') THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid goal status';
 END IF;

 IF p_new_status = 'Completed' AND p_new_progress <> 100 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A completed goal must have 100 percent progress';
 END IF;

 SELECT COUNT(*) INTO v_goal_exists FROM GOAL WHERE Goal_ID = p_goal_id;
 IF v_goal_exists = 0 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Goal_ID does not exist';
 END IF;

 UPDATE GOAL
 SET Progress_Percentage = p_new_progress, Status = p_new_status
 WHERE Goal_ID = p_goal_id;

 SET p_message = 'Goal progress updated successfully';
END //
DELIMITER ;

-- Function 1: Get Goal Progress Label
DROP FUNCTION IF EXISTS Get_Goal_Progress_Label;
DELIMITER //
CREATE FUNCTION Get_Goal_Progress_Label(p_progress DECIMAL(5,2))
RETURNS VARCHAR(30)
DETERMINISTIC
NO SQL
BEGIN
 IF p_progress IS NULL OR p_progress < 0 OR p_progress > 100 THEN
   RETURN 'Invalid Progress';
 ELSEIF p_progress = 100 THEN
   RETURN 'Completed';
 ELSEIF p_progress = 0 THEN
   RETURN 'Not Started';
 ELSE
   RETURN 'In Progress';
 END IF;
END //
DELIMITER ;

-- Function 2: Count Completed Goals
DROP FUNCTION IF EXISTS Count_Completed_Goals;
DELIMITER //
CREATE FUNCTION Count_Completed_Goals(p_user_id INT)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
 DECLARE v_total INT DEFAULT 0;
 IF p_user_id IS NULL THEN RETURN 0; END IF;

 SELECT COUNT(*) INTO v_total
 FROM GOAL
 WHERE User_ID = p_user_id AND Status = 'Completed';

 RETURN v_total;
END //
DELIMITER ;

-- Trigger 1: Validate Goal Before Insert
DROP TRIGGER IF EXISTS trg_goal_before_insert;
DELIMITER //
CREATE TRIGGER trg_goal_before_insert
BEFORE INSERT ON GOAL
FOR EACH ROW
BEGIN
 IF NEW.Goal_Title IS NULL OR TRIM(NEW.Goal_Title) = '' THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Goal title cannot be empty';
 END IF;

 IF NEW.Start_Date IS NULL OR NEW.Target_Date IS NULL
    OR NEW.Target_Date < NEW.Start_Date THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Target date must be on or after start date';
 END IF;

 IF NEW.Progress_Percentage IS NULL
    OR NEW.Progress_Percentage < 0 OR NEW.Progress_Percentage > 100 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Progress must be between 0 and 100';
 END IF;

 IF NEW.Status = 'Completed' AND NEW.Progress_Percentage <> 100 THEN
   SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'A completed goal must have 100 percent progress';
 END IF;
END //
DELIMITER ;

-- Trigger 2: Log Goal Updates
DROP TRIGGER IF EXISTS trg_goal_after_update;
DELIMITER //
CREATE TRIGGER trg_goal_after_update
AFTER UPDATE ON GOAL
FOR EACH ROW
BEGIN
 IF OLD.Progress_Percentage <> NEW.Progress_Percentage
    OR OLD.Status <> NEW.Status THEN
   INSERT INTO GOAL_AUDIT_LOG
     (Goal_ID, Old_Progress, New_Progress, Old_Status, New_Status)
   VALUES
     (OLD.Goal_ID, OLD.Progress_Percentage, NEW.Progress_Percentage,
      OLD.Status, NEW.Status);
 END IF;
END //
DELIMITER ;

-- Verification calls (run separately after creating the stored programs):
-- CALL Generate_User_Goal_Report();
-- CALL Generate_User_Skill_Report();
-- SET @new_id = NULL; SET @msg = '';
-- CALL Add_New_Goal(1, 'Complete SQL Practice', 'Finish core SQL exercises',
--                   '2026-12-08', '2027-01-15', 'High', @new_id, @msg);
-- SELECT @new_id AS New_Goal_ID, @msg AS Message;
-- SET @msg = '';
-- CALL Update_Goal_Progress(1, 50.00, 'In Progress', @msg);
-- SELECT @msg AS Message;
-- SELECT Get_Goal_Progress_Label(60.00);
-- SELECT Count_Completed_Goals(1);
-- SHOW TRIGGERS FROM progressly_db;
