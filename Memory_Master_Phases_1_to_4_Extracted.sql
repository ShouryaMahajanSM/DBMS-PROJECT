17
DROP DATABASE IF EXISTS memory_master;
CREATE DATABASE memory_master
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;
USE memory_master;
CREATE TABLE Admin (
    Admin_ID INT AUTO_INCREMENT,
    Name VARCHAR(100) NOT NULL,
    Email VARCHAR(255) NOT NULL,
    Password_Hash VARCHAR(255) NOT NULL,
    Created_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Admin PRIMARY KEY (Admin_ID),
    CONSTRAINT UQ_Admin_Email UNIQUE (Email)
) ENGINE=InnoDB;
CREATE TABLE Player (
    Player_ID INT AUTO_INCREMENT,
    Name VARCHAR(100) NOT NULL,
    Email VARCHAR(255) NOT NULL,
    Password_Hash VARCHAR(255) NOT NULL,
    Registration_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Player PRIMARY KEY (Player_ID),
    CONSTRAINT UQ_Player_Email UNIQUE (Email)
) ENGINE=InnoDB;
CREATE TABLE Achievement (
    Achievement_ID INT AUTO_INCREMENT,
    Achievement_Name VARCHAR(100) NOT NULL,
    Description VARCHAR(255) NOT NULL,
    Requirement VARCHAR(255) NOT NULL,
    Badge_Icon VARCHAR(100) NULL,
    CONSTRAINT PK_Achievement PRIMARY KEY (Achievement_ID),
    CONSTRAINT UQ_Achievement_Name UNIQUE (Achievement_Name)
) ENGINE=InnoDB;
CREATE TABLE Game_Mode (
    Mode_ID INT AUTO_INCREMENT,
    Mode_Name VARCHAR(50) NOT NULL,
    Difficulty ENUM('Easy', 'Medium', 'Hard') NOT NULL,
    Grid_Rows TINYINT UNSIGNED NOT NULL,
    Grid_Columns TINYINT UNSIGNED NOT NULL,
    Number_of_Pairs SMALLINT UNSIGNED NOT NULL,
    Time_Limit SMALLINT UNSIGNED NOT NULL COMMENT 'Time limit in seconds',
    Admin_ID INT NOT NULL,
    CONSTRAINT PK_Game_Mode PRIMARY KEY (Mode_ID),
    CONSTRAINT UQ_Game_Mode_Name UNIQUE (Mode_Name),
    CONSTRAINT FK_GameMode_Admin FOREIGN KEY (Admin_ID)
        REFERENCES Admin (Admin_ID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT CHK_Grid_Dimensions CHECK (Grid_Rows > 0 AND Grid_Columns > 0),
    CONSTRAINT CHK_Number_of_Pairs CHECK (Number_of_Pairs = (Grid_Rows * Grid_Columns) / 2),
    CONSTRAINT CHK_Time_Limit CHECK (Time_Limit > 0)
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
15
18
) ENGINE=InnoDB;
CREATE TABLE Leaderboard (
    Leaderboard_ID INT AUTO_INCREMENT,
    Leaderboard_Name VARCHAR(100) NOT NULL DEFAULT 'Global Memory Master Leaderboard',
    Admin_ID INT NOT NULL,
    Last_Updated DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT PK_Leaderboard PRIMARY KEY (Leaderboard_ID),
    CONSTRAINT UQ_Leaderboard_Admin UNIQUE (Admin_ID),
    CONSTRAINT FK_Leaderboard_Admin FOREIGN KEY (Admin_ID)
        REFERENCES Admin (Admin_ID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE Game_Session (
    Session_ID INT AUTO_INCREMENT,
    Player_ID INT NOT NULL,
    Mode_ID INT NOT NULL,
    Session_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Moves SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    Time_Taken SMALLINT UNSIGNED NOT NULL DEFAULT 0 COMMENT 'Time elapsed in seconds',
    Session_Status ENUM('In_Progress', 'Completed', 'Abandoned') NOT NULL DEFAULT 'In_Progress',
    CONSTRAINT PK_Game_Session PRIMARY KEY (Session_ID),
    CONSTRAINT FK_Session_Player FOREIGN KEY (Player_ID)
        REFERENCES Player (Player_ID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT FK_Session_Mode FOREIGN KEY (Mode_ID)
        REFERENCES Game_Mode (Mode_ID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT CHK_Moves_NonNegative CHECK (Moves >= 0),
    CONSTRAINT CHK_TimeTaken_NonNegative CHECK (Time_Taken >= 0)
) ENGINE=InnoDB;
CREATE TABLE Game_Result (
    Result_ID INT AUTO_INCREMENT,
    Session_ID INT NOT NULL,
    Result_Type ENUM('Win', 'Loss', 'Incomplete') NOT NULL,
    Description VARCHAR(255) NOT NULL,
    CONSTRAINT PK_Game_Result PRIMARY KEY (Result_ID),
    CONSTRAINT UQ_GameResult_Session UNIQUE (Session_ID),
    CONSTRAINT FK_GameResult_Session FOREIGN KEY (Session_ID)
        REFERENCES Game_Session (Session_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Score (
    Score_ID INT AUTO_INCREMENT,
    Session_ID INT NOT NULL,
    Points INT NOT NULL,
    Performance_Level VARCHAR(50) NOT NULL,
    Calculated_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Score PRIMARY KEY (Score_ID),
    CONSTRAINT UQ_Score_Session UNIQUE (Session_ID),
    CONSTRAINT FK_Score_Session FOREIGN KEY (Session_ID)
        REFERENCES Game_Session (Session_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT CHK_Points_NonNegative CHECK (Points >= 0)
) ENGINE=InnoDB;
CREATE TABLE Player_Achievement (
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
16
19
    Player_ID INT NOT NULL,
    Achievement_ID INT NOT NULL,
    Earned_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Player_Achievement PRIMARY KEY (Player_ID, Achievement_ID),
    CONSTRAINT FK_PA_Player FOREIGN KEY (Player_ID)
        REFERENCES Player (Player_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT FK_PA_Achievement FOREIGN KEY (Achievement_ID)
        REFERENCES Achievement (Achievement_ID)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE Leaderboard_Entry (
    Entry_ID INT AUTO_INCREMENT,
    Leaderboard_ID INT NOT NULL,
    Score_ID INT NOT NULL,
    Ranking INT NOT NULL,
    Recorded_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Leaderboard_Entry PRIMARY KEY (Entry_ID),
    CONSTRAINT UQ_Entry_Score UNIQUE (Score_ID),
    CONSTRAINT UQ_Leaderboard_Ranking UNIQUE (Leaderboard_ID, Ranking),
    CONSTRAINT FK_LE_Leaderboard FOREIGN KEY (Leaderboard_ID)
        REFERENCES Leaderboard (Leaderboard_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT FK_LE_Score FOREIGN KEY (Score_ID)
        REFERENCES Score (Score_ID)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT CHK_Ranking_Positive CHECK (Ranking > 0)
) ENGINE=InnoDB;
CREATE INDEX IDX_Session_Player_Date ON Game_Session (Player_ID, Session_Date);
CREATE INDEX IDX_Session_Mode ON Game_Session (Mode_ID);
CREATE INDEX IDX_Score_Points ON Score (Points DESC);
CREATE INDEX IDX_Leaderboard_Rank ON Leaderboard_Entry (Leaderboard_ID, Ranking ASC);
CREATE INDEX IDX_Player_Achievement_Date ON Player_Achievement (Earned_Date);
DELIMITER //
CREATE TRIGGER trg_prevent_score_for_incomplete_session
BEFORE INSERT ON Score
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT Session_Status INTO v_status
    FROM Game_Session
    WHERE Session_ID = NEW.Session_ID;
    IF v_status IS NULL OR v_status <> 'Completed' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Business Rule Violation: Incomplete or abandoned game sessions cannot generate a score.';
    END IF;
END //
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
17
CREATE TRIGGER trg_validate_leaderboard_entry
BEFORE INSERT ON Leaderboard_Entry
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20);
    SELECT gs.Session_Status INTO v_status
    FROM Score sc
    INNER JOIN Game_Session gs ON sc.Session_ID = gs.Session_ID
    WHERE sc.Score_ID = NEW.Score_ID;
20
DELIMITER ;
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
18
    IF v_status IS NULL OR v_status <> 'Completed' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Only scores from completed sessions may be recorded on the
leaderboard.';
    END IF;
END //
DELIMITER ;
Trigger checks at a glance
Score eligibility Rejects a score when its linked session is not Completed.
Leaderboard eligibility Rejects a leaderboard entry when its linked session is not Completed.
These rules are represented in the SQL shown above. The script has not been live-executed for this report; refer to the testing section for the
validation limitation.
Trigger checks at a glance
Score eligibility Rejects a score when its linked session is not Completed.
Leaderboard eligibility Rejects a leaderboard entry when its linked session is not Completed.
These rules are represented in the SQL shown above. The script has not been live-executed for this report; refer to the testing section for the
validation limitation.
Trigger checks at a glance
Score eligibility Rejects a score when its linked session is not Completed.
Leaderboard eligibility Rejects a leaderboard entry when its linked session is not Completed.
These rules are represented in the SQL shown above. The script has not been live-executed for this report; refer to the testing section for the
validation limitation.
22
INSERT INTO Admin (Admin_ID, Name, Email, Password_Hash, Created_At) VALUES
(1, 'Sourabh Kumar', 'sourabh.admin@memorymaster.edu', '$2y$12$e8Fk8jQdJ0T1W0G2v9Y8rO5B6U7C8Z9X1A2B3C4D5E6F7G8H9I0J1', '2026-08-0
1 09:00:00'),
(2, 'Pooja Sharma', 'pooja.sharma@memorymaster.edu', '$2y$12$K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6A7B8C9D0E1F2G3H4I5J6', '2026-08-15 1
0:30:00'),
(3, 'Rajesh Patel', 'rajesh.patel@memorymaster.edu', '$2y$12$Z9Y8X7W6V5U4T3S2R1Q0P9O8N7M6L5K4J3I2H1G0F9E8D7C6B5A4', '2026-09-01 1
1:15:00');
INSERT INTO Player (Player_ID, Name, Email, Password_Hash, Registration_Date) VALUES
(1, 'Shourya Mahajan', 'shourya.mahajan@gmail.com', '$2y$12$A1B2C3D4E5F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6', '2026-09-05 1
4:20:00'),
(2, 'Aarav Mehta', 'aarav.mehta@outlook.com', '$2y$12$B2C3D4E5F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6A1', '2026-09-08 16:45:0
0'),
(3, 'Diya Sen', 'diya.sen@yahoo.com', '$2y$12$C3D4E5F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6A1B2', '2026-09-12 11:10:00'),
(4, 'Kabir Verma', 'kabir.verma@gmail.com', '$2y$12$D4E5F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6A1B2C3', '2026-09-18 19:30:0
0'),
(5, 'Ananya Iyer', 'ananya.iyer@gmail.com', '$2y$12$E5F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6A1B2C3D4', '2026-09-25 08:50:0
0'),
(6, 'Rohan Gupta', 'rohan.gupta@hotmail.com', '$2y$12$F6G7H8I9J0K1L2M3N4O5P6Q7R8S9T0U1V2W3X4Y5Z6A1B2C3D4E5', '2026-10-01 12:00:0
0');
INSERT INTO Game_Mode (Mode_ID, Mode_Name, Difficulty, Grid_Rows, Grid_Columns, Number_of_Pairs, Time_Limit, Admin_ID) VALUES
(1, 'Quick Warmup 2x2', 'Easy', 2, 2, 2, 30, 1),
(2, 'Classic Grid 4x4', 'Medium', 4, 4, 8, 90, 1),
(3, 'Challenger 6x6', 'Hard', 6, 6, 18, 180, 2),
(4, 'Master Mind 6x8', 'Hard', 6, 8, 24, 240, 2);
INSERT INTO Leaderboard (Leaderboard_ID, Leaderboard_Name, Admin_ID, Last_Updated) VALUES
(1, 'Global Memory Master Leaderboard', 1, '2026-10-15 18:00:00');
INSERT INTO Achievement (Achievement_ID, Achievement_Name, Description, Requirement, Badge_Icon) VALUES
(1, 'First Match', 'Complete your very first game session', 'Complete 1 game session', 'badge_first_match.png'),
(2, 'Speed Demon', 'Complete a game mode in under 30 seconds', 'Finish any game in < 30s', 'badge_speed_demon.png'),
(3, 'Memory Maestro', 'Complete the Challenger 6x6 grid on Hard difficulty', 'Win Challenger 6x6', 'badge_maestro.png'),
(4, 'Perfect Recall', 'Win a game session with minimum possible moves', 'Moves equals Number_of_Pairs', 'badge_perfect.png'),
(5, 'Century Club', 'Score over 1,000 cumulative points', 'Cumulative points >= 1000', 'badge_century.png'),
(6, 'Flawless Victory', 'Complete Master Mind 6x8 without a single timeout', 'Win Master Mind 6x8', 'badge_flawless.png');
INSERT INTO Player_Achievement (Player_ID, Achievement_ID, Earned_Date) VALUES
(1, 1, '2026-09-05 15:00:00'),
(1, 2, '2026-09-10 18:22:00'),
(1, 3, '2026-09-20 20:10:00'),
(2, 1, '2026-09-08 17:05:00'),
(2, 2, '2026-09-12 14:15:00'),
(3, 1, '2026-09-12 11:40:00'),
(3, 4, '2026-09-15 19:10:00'),
(4, 1, '2026-09-18 20:00:00'),
(5, 1, '2026-09-25 09:30:00'),
(5, 3, '2026-10-02 21:00:00');
INSERT INTO Game_Session (Session_ID, Player_ID, Mode_ID, Session_Date, Moves, Time_Taken, Session_Status) VALUES
(1, 1, 2, '2026-10-10 14:00:00', 16, 45, 'Completed'),
(2, 1, 3, '2026-10-11 15:30:00', 38, 120, 'Completed'),
(3, 2, 2, '2026-10-12 11:15:00', 18, 52, 'Completed'),
(4, 3, 1, '2026-10-12 16:40:00', 4, 18, 'Completed'),
(5, 4, 2, '2026-10-13 18:20:00', 25, 88, 'Completed'),
(6, 5, 3, '2026-10-14 10:05:00', 42, 140, 'Completed'),
(7, 2, 3, '2026-10-14 14:50:00', 50, 180, 'Completed'),
(8, 1, 4, '2026-10-15 16:00:00', 12, 60, 'In_Progress'),
(9, 3, 2, '2026-10-15 17:10:00', 8, 35, 'Abandoned'),
(10, 6, 1, '2026-10-15 18:00:00', 6, 25, 'Completed');
INSERT INTO Game_Result (Result_ID, Session_ID, Result_Type, Description) VALUES
(1, 1, 'Win', 'Successfully matched all 8 pairs in 45 seconds with 16 moves.'),
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
20
23
(2, 2, 'Win', 'Challenger 6x6 solved in 120 seconds with 38 moves.'),
(3, 3, 'Win', 'Classic 4x4 completed in 52 seconds with 18 moves.'),
(4, 4, 'Win', 'Flawless 2x2 warmup in 18 seconds with perfect 4 moves.'),
(5, 5, 'Win', 'Classic 4x4 completed in 88 seconds with 25 moves.'),
(6, 6, 'Win', 'Challenger 6x6 solved in 140 seconds with 42 moves.'),
(7, 7, 'Loss', 'Time expired before all 18 pairs were matched.'),
(8, 8, 'Incomplete', 'Game session currently active and in progress.'),
(9, 9, 'Incomplete', 'Player navigated away; session marked abandoned.'),
(10, 10, 'Win', 'Quick 2x2 warmup completed in 25 seconds.');
INSERT INTO Score (Score_ID, Session_ID, Points, Performance_Level, Calculated_At) VALUES
(1, 1, 850, 'Master', '2026-10-10 14:01:00'),
(2, 2, 1420, 'Grandmaster', '2026-10-11 15:32:00'),
(3, 3, 780, 'Proficient', '2026-10-12 11:16:00'),
(4, 4, 400, 'Beginner', '2026-10-12 16:41:00'),
(5, 5, 620, 'Intermediate', '2026-10-13 18:22:00'),
(6, 6, 1310, 'Master', '2026-10-14 10:08:00'),
(7, 7, 210, 'Novice', '2026-10-14 14:53:00'),
(8, 10, 380, 'Beginner', '2026-10-15 18:01:00');
INSERT INTO Leaderboard_Entry (Entry_ID, Leaderboard_ID, Score_ID, Ranking, Recorded_At) VALUES
(1, 1, 2, 1, '2026-10-11 15:35:00'), -- Shourya: 1420 pts
(2, 1, 6, 2, '2026-10-14 10:10:00'), -- Ananya: 1310 pts
(3, 1, 1, 3, '2026-10-10 14:05:00'), -- Shourya: 850 pts
(4, 1, 3, 4, '2026-10-12 11:20:00'), -- Aarav: 780 pts
(5, 1, 5, 5, '2026-10-13 18:25:00'); -- Kabir: 620 pts
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
21
24
10.2 Demonstration Queries (Q1–Q14)
SELECT
    Player_ID,
    Name AS Player_Name,
    Email,
    Registration_Date
FROM Player
ORDER BY Player_ID ASC;
SELECT
    gm.Mode_ID,
    gm.Mode_Name,
    gm.Difficulty,
    CONCAT(gm.Grid_Rows, 'x', gm.Grid_Columns) AS Grid_Dimensions,
    gm.Number_of_Pairs,
    gm.Time_Limit AS Time_Limit_Sec,
    adm.Name AS Configured_By_Admin
FROM Game_Mode gm
INNER JOIN Admin adm ON gm.Admin_ID = adm.Admin_ID
ORDER BY gm.Mode_ID ASC;
SELECT
    gs.Session_ID,
    gm.Mode_Name,
    gm.Difficulty,
    gs.Session_Date,
    gs.Moves,
    gs.Time_Taken,
    gs.Session_Status,
    gr.Result_Type,
    sc.Points
FROM Game_Session gs
INNER JOIN Game_Mode gm ON gs.Mode_ID = gm.Mode_ID
LEFT JOIN Game_Result gr ON gs.Session_ID = gr.Session_ID
LEFT JOIN Score sc ON gs.Session_ID = sc.Session_ID
WHERE gs.Player_ID = 1
ORDER BY gs.Session_Date DESC;
SELECT
    p.Player_ID,
    p.Name AS Player_Name,
    p.Email,
    COUNT(gs.Session_ID) AS Total_Sessions_Played,
    SUM(CASE WHEN gs.Session_Status = 'Completed' THEN 1 ELSE 0 END) AS Completed_Sessions
FROM Player p
LEFT JOIN Game_Session gs ON p.Player_ID = gs.Player_ID
GROUP BY p.Player_ID, p.Name, p.Email
ORDER BY Total_Sessions_Played DESC;
SELECT
    p.Player_ID,
    p.Name AS Player_Name,
    COALESCE(MAX(sc.Points), 0) AS Highest_Score,
    COUNT(sc.Score_ID) AS Total_Scored_Games
FROM Player p
LEFT JOIN Game_Session gs ON p.Player_ID = gs.Player_ID
LEFT JOIN Score sc ON gs.Session_ID = sc.Session_ID
GROUP BY p.Player_ID, p.Name
ORDER BY Highest_Score DESC;
SELECT
    le.Ranking,
    p.Name AS Player_Name,
    gm.Mode_Name,
    gm.Difficulty,
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
22
25
    sc.Points,
    sc.Performance_Level,
    gs.Moves,
    gs.Time_Taken,
    le.Recorded_At
FROM Leaderboard_Entry le
INNER JOIN Score sc ON le.Score_ID = sc.Score_ID
INNER JOIN Game_Session gs ON sc.Session_ID = gs.Session_ID
INNER JOIN Player p ON gs.Player_ID = p.Player_ID
INNER JOIN Game_Mode gm ON gs.Mode_ID = gm.Mode_ID
ORDER BY le.Ranking ASC
LIMIT 10;
SELECT
    p.Player_ID,
    p.Name AS Player_Name,
    COUNT(DISTINCT gs.Session_ID) AS Total_Games,
    SUM(CASE WHEN gr.Result_Type = 'Win' THEN 1 ELSE 0 END) AS Total_Wins,
    COALESCE(SUM(sc.Points), 0) AS Cumulative_Points,
    COALESCE(ROUND(AVG(sc.Points), 2), 0.00) AS Average_Score
FROM Player p
LEFT JOIN Game_Session gs ON p.Player_ID = gs.Player_ID
LEFT JOIN Game_Result gr ON gs.Session_ID = gr.Session_ID
LEFT JOIN Score sc ON gs.Session_ID = sc.Session_ID
GROUP BY p.Player_ID, p.Name
ORDER BY Cumulative_Points DESC, Total_Wins DESC;
SELECT
    gs.Session_ID,
    p.Name AS Player_Name,
    gm.Mode_Name,
    gs.Session_Date,
    gs.Moves,
    gs.Time_Taken,
    gr.Result_Type,
    gr.Description AS Outcome_Summary,
    COALESCE(sc.Points, 0) AS Points_Earned
FROM Game_Session gs
INNER JOIN Player p ON gs.Player_ID = p.Player_ID
INNER JOIN Game_Mode gm ON gs.Mode_ID = gm.Mode_ID
LEFT JOIN Game_Result gr ON gs.Session_ID = gr.Session_ID
LEFT JOIN Score sc ON gs.Session_ID = sc.Session_ID
ORDER BY gs.Session_Date DESC;
SELECT
    p.Player_ID,
    p.Name AS Player_Name,
    ach.Achievement_Name,
    ach.Description AS Achievement_Criteria,
    pa.Earned_Date
FROM Player p
INNER JOIN Player_Achievement pa ON p.Player_ID = pa.Player_ID
INNER JOIN Achievement ach ON pa.Achievement_ID = ach.Achievement_ID
ORDER BY p.Player_ID ASC, pa.Earned_Date ASC;
SELECT
    ach.Achievement_ID,
    ach.Achievement_Name,
    ach.Requirement,
    COUNT(pa.Player_ID) AS Total_Players_Earned
FROM Achievement ach
LEFT JOIN Player_Achievement pa ON ach.Achievement_ID = pa.Achievement_ID
GROUP BY ach.Achievement_ID, ach.Achievement_Name, ach.Requirement
ORDER BY Total_Players_Earned DESC, ach.Achievement_ID ASC;
SELECT
    gs.Session_Status,
    COUNT(*) AS Session_Count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM Game_Session), 2) AS Percentage_Of_Total
FROM Game_Session gs
GROUP BY gs.Session_Status;
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
23
26
SELECT
    gs.Session_ID,
    p.Name AS Player_Name,
    gm.Mode_Name,
    gs.Session_Date,
    gs.Session_Status,
    gr.Result_Type,
    CASE
        WHEN sc.Score_ID IS NULL THEN 'NO SCORE (Preserved Business Rule)'
        ELSE 'SCORE PRESENT'
    END AS Score_Eligibility_Audit
FROM Game_Session gs
INNER JOIN Player p ON gs.Player_ID = p.Player_ID
INNER JOIN Game_Mode gm ON gs.Mode_ID = gm.Mode_ID
LEFT JOIN Game_Result gr ON gs.Session_ID = gr.Session_ID
LEFT JOIN Score sc ON gs.Session_ID = sc.Session_ID
WHERE sc.Score_ID IS NULL;
SELECT
    le.Entry_ID,
    le.Ranking,
    gs.Session_ID,
    p.Name AS Player_Name,
    gs.Session_Status,
    gr.Result_Type,
    sc.Points
FROM Leaderboard_Entry le
INNER JOIN Score sc ON le.Score_ID = sc.Score_ID
INNER JOIN Game_Session gs ON sc.Session_ID = gs.Session_ID
INNER JOIN Player p ON gs.Player_ID = p.Player_ID
LEFT JOIN Game_Result gr ON gs.Session_ID = gr.Session_ID
WHERE gs.Session_Status <> 'Completed';
SELECT
    gm.Mode_ID,
    gm.Mode_Name,
    gm.Difficulty,
    COUNT(gs.Session_ID) AS Total_Sessions_Played,
    COALESCE(AVG(gs.Moves), 0) AS Avg_Moves,
    COALESCE(AVG(gs.Time_Taken), 0) AS Avg_Time_Seconds
FROM Game_Mode gm
LEFT JOIN Game_Session gs ON gm.Mode_ID = gs.Mode_ID
GROUP BY gm.Mode_ID, gm.Mode_Name, gm.Difficulty
ORDER BY Total_Sessions_Played DESC;
10/16/26, 6:42 PM Memory Master — DBMS Phase 2 Final SubmissionMEMORY MASTER  |  DBMS PHASE 2
24
MEMORY MASTER | DBMS PHASE 3
The companion script targets MySQL 8.0 and uses InnoDB. It creates the database, tables in foreign-key order, keys,
checks, INSERT and UPDATE validation triggers, indexes, sample records, a function, procedures and verification
queries. The full executable script is delivered separately to keep this report readable.
Implementation order
1. Create Admin, Player and Achievement, which have no foreign-key dependencies.
2. Create Grid_Configuration and Game_Mode, then Leaderboard.
3. Create Game_Session, followed by Game_Result and Score.
4. Create Player_Achievement and Leaderboard_Entry.
5. Create business-rule triggers and procedural SQL routines.
6. Insert parent records before their child records and run verification SELECT statements.
Representative DDL
CREATE TABLE Grid_Configuration (
  Grid_Rows TINYINT UNSIGNED NOT NULL,
  Grid_Columns TINYINT UNSIGNED NOT NULL,
  Number_of_Pairs SMALLINT UNSIGNED NOT NULL,
  PRIMARY KEY (Grid_Rows, Grid_Columns),
  CHECK (Number_of_Pairs = Grid_Rows * Grid_Columns / 2)
) ENGINE=InnoDB;
CREATE TABLE Game_Mode (
  Mode_ID INT AUTO_INCREMENT PRIMARY KEY,
  Mode_Name VARCHAR(50) NOT NULL UNIQUE,
  Difficulty ENUM(’Easy’,’Medium’,’Hard’) NOT NULL,
  Grid_Rows TINYINT UNSIGNED NOT NULL,
  Grid_Columns TINYINT UNSIGNED NOT NULL,
  Time_Limit SMALLINT UNSIGNED NOT NULL,
  Admin_ID INT NOT NULL,
  FOREIGN KEY (Grid_Rows, Grid_Columns)
    REFERENCES Grid_Configuration(Grid_Rows, Grid_Columns),
  FOREIGN KEY (Admin_ID) REFERENCES Admin(Admin_ID)
) ENGINE=InnoDB;
The script stores passwords as hashes, not plaintext. Sample hashes are explicitly demo strings and are not usable
credentials. Grid dimension pairs are inserted once and referenced by modes.
10. MySQL Implementation
13
MEMORY MASTER | DBMS PHASE 3
11. Sample Data and Query Verification
14
The SQL file inserts representative records across all eleven relations: one administrator, two players, two achievements, three
grid configurations, three modes, one leaderboard, four sessions, four results, three scores, three player-achievement rows and one
leaderboard entry.
Required query coverage
Purpose Query joins or operation Expected meaning
Schema inventory SHOW TABLES; DESCRIBE Game_Mode; Shows eleven relations and mode columns after the split.
Player session history Player JOIN Game_Session JOIN Game_Mode Lists each player session and its selected mode.
Session outcomes Game_Session LEFT JOIN Game_Result LEFT JOIN Score Shows result and score where present; the abandoned session has no score.
Achievement awards Player JOIN Player_Achievement JOIN Achievement Shows earned badges and dates.
Leaderboard Leaderboard_Entry JOIN Leaderboard JOIN Score JOIN Game_Session JOIN Player Shows ranked qualifying wins with player and points.
Grid dependency SELECT * FROM Grid_Configuration Displays one pair count per row/column pair.
Points routine SELECT fn_player_total_points(101); Returns the sum of score points for Player_ID 101.
Constraint checks
• Duplicate player email is rejected by UQ_Player_Email.
• A second Game_Result for Session_ID 1001 is rejected by UQ_GameResult_Session.
• A second Score for Session_ID 1001 is rejected by UQ_Score_Session.
• A Score for abandoned session 1003 is rejected by trg_prevent_score_for_incomplete_session.
• Points = -1 is rejected by CHK_Score_Points.
• A 2 x 4 grid with three pairs is rejected by CHK_Number_of_Pairs.
• A duplicate rank 1 on Leaderboard_ID 1 is rejected by UQ_LeaderboardEntry_Ranking.
• A non-winning Score is rejected from Leaderboard_Entry by trg_validate_leaderboard_entry.
• A session using missing Player_ID 9999 is rejected by FK_Session_Player.
Each negative case is caught by a local exception handler and rolled back. Six UPDATE/DELETE checks run separately to protect stored leaderboard
eligibility.
MEMORY MASTER | DBMS PHASE 3
12. Procedural SQL Use Cases
15
Trigger: score only for completed sessions
The BEFORE INSERT trigger checks session status. Missing or non-completed sessions raise SQLSTATE 45000; the foreign key
checks existence.
INSERT INTO Score (Session_ID, Points, Performance_Level)
VALUES (1003, 10, 'Novice');  -- rejected: session 1003 is Abandoned
Trigger: leaderboard entry only for completed wins
The BEFORE INSERT trigger joins Score, Game_Session and Game_Result; only completed wins qualify. UNIQUE constraints
prevent duplicate scores and ranks.
UPDATE and DELETE validation
Six checks preserve eligibility: a scored session must stay Completed; leaderboard results must stay Win; replacement scores must qualify; scores cannot
move to a losing session; and linked results cannot be reassigned or deleted.
Function: total points
fn_player_total_points(Player_ID) sums a player’s Score rows and returns zero when none exist.
SELECT fn_player_total_points(101) AS Total_Points;
Procedures, cursor and handlers
sp_player_total_points_cursor sums scores using a cursor; NOT FOUND ends the loop and SQLEXCEPTION re-signals errors. sp_player_game_history
returns session, mode, result and points; LEFT JOIN retains sessions without scores.
CALL sp_player_total_points_cursor(101);
CALL sp_player_game_history(101);
MEMORY MASTER | DBMS PHASE 3
13. Verification Evidence and Manual Capture List
16
The final SQL completed successfully on an isolated MySQL Community Server 8.0.46 instance. SHOW TABLES returned all
eleven relations, documented queries and procedures ran, and all nine negative tests plus six UPDATE/DELETE checks returned
PASS: rejected.
These are genuine command-line execution results. MySQL Workbench is not installed here, so no Workbench screenshots are included or represented as
captured. Use the checklist below only if visual evidence is required for submission.
Optional capture Workbench view to capture
Figure 1. Database created CREATE DATABASE / USE output or visible schema.
Figure 2. Tables created SHOW TABLES; show all eleven relations.
Figure 3. Table structure DESCRIBE Player, Game_Mode and Grid_Configuration.
Figure 4. Sample rows SELECT output from representative relations.
Figure 5. Player and session join Run the Player–Game_Session–Game_Mode query.
Figure 6. Result and score join Show the abandoned session with no score.
Figure 7. Achievement and board joins Run the achievement and leaderboard queries.
Figure 8. Constraint rejection Run one invalid insert separately; capture the MySQL error.
Figure 9. Procedural SQL Show function SELECT and procedure CALL results.
For screenshots, execute the valid schema and seed data first, then run each invalid statement separately. Exclude credentials and password values.
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script
The following pages reproduce the final companion SQL file in full, including its schema,
seed rows, triggers, procedures, nine negative tests, six UPDATE/DELETE checks and queries.
CREATE DATABASE IF NOT EXISTS memory_master
  CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE memory_master;
CREATE TABLE Admin (
    Admin_ID INT AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(100) NOT NULL,
    Email VARCHAR(255) NOT NULL,
    Password_Hash VARCHAR(255) NOT NULL,
    Created_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT UQ_Admin_Email UNIQUE (Email)
) ENGINE=InnoDB;
CREATE TABLE Player (
    Player_ID INT AUTO_INCREMENT PRIMARY KEY,
    Name VARCHAR(100) NOT NULL,
    Email VARCHAR(255) NOT NULL,
    Password_Hash VARCHAR(255) NOT NULL,
    Registration_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT UQ_Player_Email UNIQUE (Email)
) ENGINE=InnoDB;
CREATE TABLE Achievement (
    Achievement_ID INT AUTO_INCREMENT PRIMARY KEY,
    Achievement_Name VARCHAR(100) NOT NULL,
    Description VARCHAR(255) NOT NULL,
    Requirement VARCHAR(255) NOT NULL,
    Badge_Icon VARCHAR(100) NULL,
    CONSTRAINT UQ_Achievement_Name UNIQUE (Achievement_Name)
) ENGINE=InnoDB;
CREATE TABLE Grid_Configuration (
    Grid_Rows TINYINT UNSIGNED NOT NULL,
    Grid_Columns TINYINT UNSIGNED NOT NULL,
    Number_of_Pairs SMALLINT UNSIGNED NOT NULL,
    CONSTRAINT PK_Grid_Configuration PRIMARY KEY (Grid_Rows, Grid_Columns),
    CONSTRAINT CHK_Grid_Dimensions CHECK (Grid_Rows > 0 AND Grid_Columns > 0),
    CONSTRAINT CHK_Grid_Even_Card_Count
      CHECK (MOD(Grid_Rows * Grid_Columns, 2) = 0),
    CONSTRAINT CHK_Number_of_Pairs
      CHECK (Number_of_Pairs = (Grid_Rows * Grid_Columns) / 2)
) ENGINE=InnoDB;
CREATE TABLE Game_Mode (
    Mode_ID INT AUTO_INCREMENT PRIMARY KEY,
    Mode_Name VARCHAR(50) NOT NULL,
    Difficulty ENUM('Easy', 'Medium', 'Hard') NOT NULL,
    Grid_Rows TINYINT UNSIGNED NOT NULL,
    Grid_Columns TINYINT UNSIGNED NOT NULL,
    Time_Limit SMALLINT UNSIGNED NOT NULL,
    Admin_ID INT NOT NULL,
    CONSTRAINT UQ_Game_Mode_Name UNIQUE (Mode_Name),
    CONSTRAINT CHK_Time_Limit CHECK (Time_Limit > 0),
    CONSTRAINT FK_GameMode_Grid FOREIGN KEY (Grid_Rows, Grid_Columns)
      REFERENCES Grid_Configuration (Grid_Rows, Grid_Columns)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_GameMode_Admin FOREIGN KEY (Admin_ID)
      REFERENCES Admin (Admin_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
23
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
CREATE TABLE Leaderboard (
    Leaderboard_ID INT AUTO_INCREMENT PRIMARY KEY,
    Leaderboard_Name VARCHAR(100) NOT NULL,
    Admin_ID INT NOT NULL,
    Last_Updated DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT UQ_Leaderboard_Admin UNIQUE (Admin_ID),
    CONSTRAINT FK_Leaderboard_Admin FOREIGN KEY (Admin_ID)
      REFERENCES Admin (Admin_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;
CREATE TABLE Game_Session (
    Session_ID INT AUTO_INCREMENT PRIMARY KEY,
    Player_ID INT NOT NULL,
    Mode_ID INT NOT NULL,
    Session_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Moves SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    Time_Taken SMALLINT UNSIGNED NOT NULL DEFAULT 0,
    Session_Status ENUM('In_Progress', 'Completed', 'Abandoned')
      NOT NULL DEFAULT 'In_Progress',
    CONSTRAINT CHK_Session_Moves CHECK (Moves >= 0),
    CONSTRAINT CHK_Session_Time CHECK (Time_Taken >= 0),
    CONSTRAINT FK_Session_Player FOREIGN KEY (Player_ID)
      REFERENCES Player (Player_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_Session_Mode FOREIGN KEY (Mode_ID)
      REFERENCES Game_Mode (Mode_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX IDX_Session_Player_Date (Player_ID, Session_Date),
    INDEX IDX_Session_Mode (Mode_ID)
) ENGINE=InnoDB;
CREATE TABLE Game_Result (
    Result_ID INT AUTO_INCREMENT PRIMARY KEY,
    Session_ID INT NOT NULL,
    Result_Type ENUM('Win', 'Loss', 'Incomplete') NOT NULL,
    Description VARCHAR(255) NOT NULL,
    CONSTRAINT UQ_GameResult_Session UNIQUE (Session_ID),
    CONSTRAINT FK_Result_Session FOREIGN KEY (Session_ID)
      REFERENCES Game_Session (Session_ID)
      ON UPDATE CASCADE ON DELETE CASCADE
) ENGINE=InnoDB;
CREATE TABLE Score (
    Score_ID INT AUTO_INCREMENT PRIMARY KEY,
    Session_ID INT NOT NULL,
    Points INT NOT NULL,
    Performance_Level VARCHAR(50) NOT NULL,
    Calculated_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT UQ_Score_Session UNIQUE (Session_ID),
    CONSTRAINT CHK_Score_Points CHECK (Points >= 0),
    CONSTRAINT FK_Score_Session FOREIGN KEY (Session_ID)
      REFERENCES Game_Session (Session_ID)
      ON UPDATE CASCADE ON DELETE CASCADE,
    INDEX IDX_Score_Points (Points DESC)
) ENGINE=InnoDB;
CREATE TABLE Player_Achievement (
    Player_ID INT NOT NULL,
    Achievement_ID INT NOT NULL,
    Earned_Date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT PK_Player_Achievement PRIMARY KEY (Player_ID, Achievement_ID),
    CONSTRAINT FK_PA_Player FOREIGN KEY (Player_ID)
      REFERENCES Player (Player_ID)
      ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT FK_PA_Achievement FOREIGN KEY (Achievement_ID)
      REFERENCES Achievement (Achievement_ID)
      ON UPDATE CASCADE ON DELETE CASCADE,
    INDEX IDX_Player_Achievement_Date (Earned_Date)
24
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
) ENGINE=InnoDB;
CREATE TABLE Leaderboard_Entry (
    Entry_ID INT AUTO_INCREMENT PRIMARY KEY,
    Leaderboard_ID INT NOT NULL,
    Score_ID INT NOT NULL,
    Ranking INT NOT NULL,
    Recorded_At DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT UQ_LeaderboardEntry_Score UNIQUE (Score_ID),
    CONSTRAINT UQ_LeaderboardEntry_Ranking UNIQUE (Leaderboard_ID, Ranking),
    CONSTRAINT CHK_Leaderboard_Ranking CHECK (Ranking > 0),
    CONSTRAINT FK_LE_Leaderboard FOREIGN KEY (Leaderboard_ID)
      REFERENCES Leaderboard (Leaderboard_ID)
      ON UPDATE CASCADE ON DELETE CASCADE,
    CONSTRAINT FK_LE_Score FOREIGN KEY (Score_ID)
      REFERENCES Score (Score_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX IDX_Leaderboard_Rank (Leaderboard_ID, Ranking ASC)
) ENGINE=InnoDB;
DELIMITER //
CREATE TRIGGER trg_prevent_score_for_incomplete_session
BEFORE INSERT ON Score
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20) DEFAULT NULL;
    SELECT Session_Status INTO v_status
      FROM Game_Session WHERE Session_ID = NEW.Session_ID;
    IF v_status IS NULL OR v_status <> 'Completed' THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'A score can be recorded only for a completed session';
    END IF;
END//
CREATE TRIGGER trg_validate_leaderboard_entry
BEFORE INSERT ON Leaderboard_Entry
FOR EACH ROW
BEGIN
    DECLARE v_result VARCHAR(20) DEFAULT NULL;
    DECLARE v_status VARCHAR(20) DEFAULT NULL;
    SELECT gr.Result_Type, gs.Session_Status INTO v_result, v_status
      FROM Score sc
      JOIN Game_Session gs ON gs.Session_ID = sc.Session_ID
      JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
      WHERE sc.Score_ID = NEW.Score_ID;
    IF v_result IS NULL OR v_status <> 'Completed' OR v_result <> 'Win' THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Only completed winning sessions can enter the leaderboard';
    END IF;
END//
CREATE TRIGGER trg_prevent_incomplete_session_status_update
BEFORE UPDATE ON Game_Session
FOR EACH ROW
BEGIN
    DECLARE v_score_count INT DEFAULT 0;
    IF NEW.Session_Status <> 'Completed' THEN
        SELECT COUNT(*) INTO v_score_count
          FROM Score WHERE Session_ID = OLD.Session_ID;
        IF v_score_count > 0 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'A session with a score must remain Completed';
        END IF;
    END IF;
END//
CREATE TRIGGER trg_prevent_nonwinning_result_update
BEFORE UPDATE ON Game_Result
FOR EACH ROW
BEGIN
25
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
    DECLARE v_entry_count INT DEFAULT 0;
    IF OLD.Result_Type = 'Win' AND NEW.Result_Type <> 'Win' THEN
        SELECT COUNT(*) INTO v_entry_count
          FROM Score sc
          JOIN Leaderboard_Entry le ON le.Score_ID = sc.Score_ID
          WHERE sc.Session_ID = OLD.Session_ID;
        IF v_entry_count > 0 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'A result with a leaderboard entry must remain Win';
        END IF;
    END IF;
END//
CREATE TRIGGER trg_validate_leaderboard_entry_update
BEFORE UPDATE ON Leaderboard_Entry
FOR EACH ROW
BEGIN
    DECLARE v_eligible_count INT DEFAULT 0;
    SELECT COUNT(*) INTO v_eligible_count
      FROM Score sc
      JOIN Game_Session gs ON gs.Session_ID = sc.Session_ID
      JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
      WHERE sc.Score_ID = NEW.Score_ID
        AND gs.Session_Status = 'Completed'
        AND gr.Result_Type = 'Win';
    IF v_eligible_count = 0 THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Leaderboard entries require a completed winning score';
    END IF;
END//
CREATE TRIGGER trg_validate_score_update
BEFORE UPDATE ON Score
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_result VARCHAR(20) DEFAULT NULL;
    DECLARE v_leaderboard_count INT DEFAULT 0;
    SELECT gs.Session_Status, gr.Result_Type INTO v_status, v_result
      FROM Game_Session gs
      LEFT JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
      WHERE gs.Session_ID = NEW.Session_ID;
    IF v_status IS NULL OR v_status <> 'Completed' THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'A score must remain attached to a completed session';
    END IF;
    SELECT COUNT(*) INTO v_leaderboard_count
      FROM Leaderboard_Entry WHERE Score_ID = OLD.Score_ID;
    IF v_leaderboard_count > 0 AND (v_result IS NULL OR v_result <> 'Win') THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'A leaderboard score must remain attached to a completed win';
    END IF;
END//
CREATE TRIGGER trg_prevent_result_reassignment
BEFORE UPDATE ON Game_Result
FOR EACH ROW
BEGIN
    DECLARE v_entry_count INT DEFAULT 0;
    IF NEW.Session_ID <> OLD.Session_ID THEN
        SELECT COUNT(*) INTO v_entry_count
          FROM Score sc
          JOIN Leaderboard_Entry le ON le.Score_ID = sc.Score_ID
          WHERE sc.Session_ID = OLD.Session_ID;
        IF v_entry_count > 0 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'A result linked to a leaderboard entry cannot be reassigned';
        END IF;
    END IF;
END//
26
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
CREATE TRIGGER trg_prevent_result_delete_with_leaderboard_entry
BEFORE DELETE ON Game_Result
FOR EACH ROW
BEGIN
    DECLARE v_entry_count INT DEFAULT 0;
    SELECT COUNT(*) INTO v_entry_count
      FROM Score sc
      JOIN Leaderboard_Entry le ON le.Score_ID = sc.Score_ID
      WHERE sc.Session_ID = OLD.Session_ID;
    IF v_entry_count > 0 THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'A result linked to a leaderboard entry cannot be deleted';
    END IF;
END//
DELIMITER ;
INSERT INTO Admin (Admin_ID, Name, Email, Password_Hash) VALUES
  (1, 'Aarav Mehta', 'aarav.admin@memorymaster.example', '$2b$demo_admin_hash');
INSERT INTO Player (Player_ID, Name, Email, Password_Hash) VALUES
  (101, 'Riya Sharma', 'riya@example.test', '$2b$demo_player_hash_1'),
  (102, 'Kabir Singh', 'kabir@example.test', '$2b$demo_player_hash_2');
INSERT INTO Achievement (Achievement_ID, Achievement_Name, Description, Requirement, Badge_Icon) VALUES
  (1, 'First Win', 'Won the first game', 'Win one completed session', 'first_win.png'),
  (2, 'Quick Match', 'Completed a game quickly', 'Finish within the mode time limit', 'quick_match.png');
INSERT INTO Grid_Configuration (Grid_Rows, Grid_Columns, Number_of_Pairs) VALUES
  (2, 2, 2), (4, 4, 8), (4, 6, 12);
INSERT INTO Game_Mode (Mode_ID, Mode_Name, Difficulty, Grid_Rows, Grid_Columns, Time_Limit, Admin_ID) VALUES
  (1, 'Starter', 'Easy', 2, 2, 120, 1),
  (2, 'Classic', 'Medium', 4, 4, 240, 1),
  (3, 'Expert', 'Hard', 4, 6, 360, 1);
INSERT INTO Leaderboard (Leaderboard_ID, Leaderboard_Name, Admin_ID) VALUES
  (1, 'Memory Master Global Board', 1);
INSERT INTO Game_Session
  (Session_ID, Player_ID, Mode_ID, Session_Date, Moves, Time_Taken, Session_Status) VALUES
  (1001, 101, 1, '2026-11-10 10:00:00', 6, 42, 'Completed'),
  (1002, 102, 2, '2026-11-11 11:30:00', 24, 185, 'Completed'),
  (1003, 101, 2, '2026-11-12 09:15:00', 5, 30, 'Abandoned'),
  (1004, 102, 1, '2026-11-13 14:00:00', 8, 60, 'Completed');
INSERT INTO Game_Result (Result_ID, Session_ID, Result_Type, Description) VALUES
  (2001, 1001, 'Win', 'All pairs were matched.'),
  (2002, 1002, 'Loss', 'The session ended without a win.'),
  (2003, 1003, 'Incomplete', 'The player left before finishing.'),
  (2004, 1004, 'Win', 'All pairs were matched.');
INSERT INTO Score (Score_ID, Session_ID, Points, Performance_Level, Calculated_At) VALUES
  (3001, 1001, 850, 'Advanced', '2026-11-10 10:01:00'),
  (3002, 1002, 420, 'Beginner', '2026-11-11 11:33:00'),
  (3003, 1004, 700, 'Intermediate', '2026-11-13 14:02:00');
INSERT INTO Player_Achievement (Player_ID, Achievement_ID, Earned_Date) VALUES
  (101, 1, '2026-11-10 10:01:00'),
  (101, 2, '2026-11-10 10:01:00'),
  (102, 1, '2026-11-11 11:33:00');
INSERT INTO Leaderboard_Entry (Entry_ID, Leaderboard_ID, Score_ID, Ranking, Recorded_At) VALUES
  (4001, 1, 3001, 1, '2026-11-10 10:02:00');
DELIMITER //
CREATE FUNCTION fn_player_total_points(p_player_id INT)
27
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
RETURNS BIGINT
READS SQL DATA
BEGIN
    DECLARE v_total BIGINT DEFAULT 0;
    SELECT COALESCE(SUM(sc.Points), 0) INTO v_total
      FROM Score sc
      JOIN Game_Session gs ON gs.Session_ID = sc.Session_ID
      WHERE gs.Player_ID = p_player_id;
    RETURN v_total;
END//
CREATE PROCEDURE sp_player_total_points_cursor(IN p_player_id INT)
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_points INT;
    DECLARE v_total BIGINT DEFAULT 0;
    DECLARE c_points CURSOR FOR
      SELECT sc.Points
        FROM Score sc JOIN Game_Session gs ON gs.Session_ID = sc.Session_ID
        WHERE gs.Player_ID = p_player_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION RESIGNAL;
    OPEN c_points;
    points_loop: LOOP
        FETCH c_points INTO v_points;
        IF v_done THEN LEAVE points_loop; END IF;
        SET v_total = v_total + v_points;
    END LOOP;
    CLOSE c_points;
    SELECT p_player_id AS Player_ID, v_total AS Total_Points;
END//
CREATE PROCEDURE sp_player_game_history(IN p_player_id INT)
BEGIN
    SELECT gs.Session_ID, gs.Session_Date, gm.Mode_Name, gs.Moves,
           gs.Time_Taken, gs.Session_Status, gr.Result_Type, sc.Points
      FROM Game_Session gs
      JOIN Game_Mode gm ON gm.Mode_ID = gs.Mode_ID
      LEFT JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
      LEFT JOIN Score sc ON sc.Session_ID = gs.Session_ID
      WHERE gs.Player_ID = p_player_id
      ORDER BY gs.Session_Date DESC;
END//
CREATE PROCEDURE sp_run_constraint_tests()
BEGIN
    DECLARE v_email VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_incomplete_score VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_grid_check VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_duplicate_rank VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_loss_entry VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_missing_player VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_duplicate_result VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_duplicate_score VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_negative_points VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_negative_session INT DEFAULT NULL;
    SET v_email = 'FAIL: duplicate email accepted';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_email = 'PASS: rejected';
        INSERT INTO Player (Name, Email, Password_Hash)
        VALUES ('Duplicate', 'riya@example.test', 'demo_hash');
    END;
    ROLLBACK;
    SET v_duplicate_result = 'FAIL: duplicate result accepted';
28
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_duplicate_result = 'PASS: rejected';
        INSERT INTO Game_Result (Session_ID, Result_Type, Description)
        VALUES (1001, 'Win', 'Duplicate result test');
    END;
    ROLLBACK;
    SET v_duplicate_score = 'FAIL: duplicate session score accepted';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_duplicate_score = 'PASS: rejected';
        INSERT INTO Score (Session_ID, Points, Performance_Level)
        VALUES (1001, 999, 'Test');
    END;
    ROLLBACK;
    SET v_incomplete_score = 'FAIL: score for abandoned session accepted';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_incomplete_score = 'PASS: rejected';
        INSERT INTO Score (Session_ID, Points, Performance_Level)
        VALUES (1003, 10, 'Novice');
    END;
    ROLLBACK;
    SET v_negative_points = 'FAIL: negative points accepted';
    START TRANSACTION;
    INSERT INTO Game_Session (Player_ID, Mode_ID, Session_Status)
    VALUES (101, 1, 'Completed');
    SET v_negative_session = LAST_INSERT_ID();
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_negative_points = 'PASS: rejected';
        INSERT INTO Score (Session_ID, Points, Performance_Level)
        VALUES (v_negative_session, -1, 'Invalid');
    END;
    ROLLBACK;
    SET v_grid_check = 'FAIL: invalid pair count accepted';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_grid_check = 'PASS: rejected';
        INSERT INTO Grid_Configuration (Grid_Rows, Grid_Columns, Number_of_Pairs)
        VALUES (2, 4, 3);
    END;
    ROLLBACK;
    SET v_duplicate_rank = 'FAIL: duplicate rank accepted';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_duplicate_rank = 'PASS: rejected';
        INSERT INTO Leaderboard_Entry (Leaderboard_ID, Score_ID, Ranking)
        VALUES (1, 3003, 1);
    END;
    ROLLBACK;
    SET v_loss_entry = 'FAIL: loss entered leaderboard';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_loss_entry = 'PASS: rejected';
        INSERT INTO Leaderboard_Entry (Leaderboard_ID, Score_ID, Ranking)
        VALUES (1, 3002, 2);
    END;
    ROLLBACK;
    SET v_missing_player = 'FAIL: missing player accepted';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_missing_player = 'PASS: rejected';
        INSERT INTO Game_Session (Player_ID, Mode_ID, Session_Status)
29
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
        VALUES (9999, 1, 'In_Progress');
    END;
    ROLLBACK;
    SELECT v_email AS Duplicate_Email,
           v_incomplete_score AS Incomplete_Session_Score,
           v_grid_check AS Invalid_Grid_Check,
           v_duplicate_rank AS Duplicate_Leaderboard_Rank,
           v_loss_entry AS Loss_Leaderboard_Entry,
           v_missing_player AS Missing_Player_FK,
           v_duplicate_result AS Duplicate_Game_Result,
           v_duplicate_score AS Duplicate_Session_Score,
           v_negative_points AS Negative_Points_Check;
END//
CREATE PROCEDURE sp_run_update_delete_tests()
BEGIN
    DECLARE v_session_update VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_result_update VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_entry_update VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_score_update VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_result_reassignment VARCHAR(80) DEFAULT 'NOT RUN';
    DECLARE v_result_delete VARCHAR(80) DEFAULT 'NOT RUN';
    SET v_session_update = 'FAIL: scored session status changed';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_session_update = 'PASS: rejected';
        UPDATE Game_Session SET Session_Status = 'Abandoned' WHERE Session_ID = 1001;
    END;
    ROLLBACK;
    SET v_result_update = 'FAIL: leaderboard win changed';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_result_update = 'PASS: rejected';
        UPDATE Game_Result SET Result_Type = 'Loss' WHERE Session_ID = 1001;
    END;
    ROLLBACK;
    SET v_entry_update = 'FAIL: ineligible score assigned';
    START TRANSACTION;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_entry_update = 'PASS: rejected';
        UPDATE Leaderboard_Entry SET Score_ID = 3002 WHERE Entry_ID = 4001;
    END;
    ROLLBACK;
    SET v_score_update = 'FAIL: leaderboard score reassigned to a loss';
    START TRANSACTION;
    DELETE FROM Score WHERE Score_ID = 3002;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_score_update = 'PASS: rejected';
        UPDATE Score SET Session_ID = 1002 WHERE Score_ID = 3001;
    END;
    ROLLBACK;
    SET v_result_reassignment = 'FAIL: leaderboard result reassigned';
    START TRANSACTION;
    DELETE FROM Game_Result WHERE Session_ID = 1002;
    BEGIN
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_result_reassignment = 'PASS: rejected';
        UPDATE Game_Result SET Session_ID = 1002 WHERE Session_ID = 1001;
    END;
    ROLLBACK;
    SET v_result_delete = 'FAIL: leaderboard result deleted';
    START TRANSACTION;
    BEGIN
30
M E M O R Y  M A S T E R  |  D B M S  P H A S E  3
Appendix H. Complete MySQL 8.0 Script (continued)
        DECLARE CONTINUE HANDLER FOR SQLEXCEPTION SET v_result_delete = 'PASS: rejected';
        DELETE FROM Game_Result WHERE Session_ID = 1001;
    END;
    ROLLBACK;
    SELECT v_session_update AS Scored_Session_Status_Update,
           v_result_update AS Leaderboard_Result_Update,
           v_entry_update AS Leaderboard_Entry_Score_Update,
           v_score_update AS Leaderboard_Score_Reassignment,
           v_result_reassignment AS Leaderboard_Result_Reassignment,
           v_result_delete AS Leaderboard_Result_Delete;
END//
DELIMITER ;
SHOW TABLES;
DESCRIBE Game_Mode;
DESCRIBE Grid_Configuration;
SELECT * FROM Grid_Configuration ORDER BY Grid_Rows, Grid_Columns;
SELECT p.Name, gs.Session_ID, gm.Mode_Name, gs.Session_Status
  FROM Player p JOIN Game_Session gs ON gs.Player_ID = p.Player_ID
  JOIN Game_Mode gm ON gm.Mode_ID = gs.Mode_ID ORDER BY gs.Session_ID;
SELECT gs.Session_ID, gs.Session_Status, gr.Result_Type, sc.Points
  FROM Game_Session gs LEFT JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
  LEFT JOIN Score sc ON sc.Session_ID = gs.Session_ID ORDER BY gs.Session_ID;
SELECT p.Name, a.Achievement_Name, pa.Earned_Date
  FROM Player p JOIN Player_Achievement pa ON pa.Player_ID = p.Player_ID
  JOIN Achievement a ON a.Achievement_ID = pa.Achievement_ID
  ORDER BY p.Player_ID, pa.Earned_Date, pa.Achievement_ID;
SELECT lb.Leaderboard_Name, le.Ranking, p.Name, sc.Points
  FROM Leaderboard_Entry le JOIN Leaderboard lb ON lb.Leaderboard_ID = le.Leaderboard_ID
  JOIN Score sc ON sc.Score_ID = le.Score_ID
  JOIN Game_Session gs ON gs.Session_ID = sc.Session_ID
  JOIN Player p ON p.Player_ID = gs.Player_ID
  ORDER BY lb.Leaderboard_ID, le.Ranking;
SELECT fn_player_total_points(101) AS Riya_Total_Points;
CALL sp_player_total_points_cursor(101);
CALL sp_player_game_history(101);
CALL sp_run_constraint_tests();
CALL sp_run_update_delete_tests();
31
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 8
Program 1 SQL: Player Session History Cursor
Complete definition extracted from Memory_Master_Phase4_Stored_Programs.sql.
DELIMITER //
CREATE PROCEDURE sp_p4_cursor_session_history(IN p_player_id INT)
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_cursor_open BOOLEAN DEFAULT FALSE;
    DECLARE v_session_id INT;
    DECLARE v_session_date DATETIME;
    DECLARE v_mode_name VARCHAR(50);
    DECLARE v_status VARCHAR(20);
    DECLARE v_result VARCHAR(20);
    DECLARE v_points INT;
    DECLARE v_history JSON DEFAULT JSON_ARRAY();
    DECLARE c_sessions CURSOR FOR
        SELECT gs.Session_ID, gs.Session_Date, gm.Mode_Name,
               gs.Session_Status, gr.Result_Type, sc.Points
          FROM Game_Session gs
          JOIN Game_Mode gm ON gm.Mode_ID = gs.Mode_ID
          LEFT JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
          LEFT JOIN Score sc ON sc.Session_ID = gs.Session_ID
         WHERE gs.Player_ID = p_player_id
         ORDER BY gs.Session_Date, gs.Session_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_cursor_open THEN
            CLOSE c_sessions;
            SET v_cursor_open = FALSE;
        END IF;
        RESIGNAL;
    END;
    IF NOT EXISTS (SELECT 1 FROM Player WHERE Player_ID = p_player_id) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Player does not exist.';
    END IF;
    OPEN c_sessions;
    SET v_cursor_open = TRUE;
    session_loop: LOOP
        FETCH c_sessions INTO v_session_id, v_session_date, v_mode_name,
                              v_status, v_result, v_points;
        IF v_done THEN
            LEAVE session_loop;
        END IF;
        SET v_history = JSON_ARRAY_APPEND(
            v_history, '$',
            JSON_OBJECT('session_id', v_session_id,
                        'session_date', v_session_date,
                        'mode_name', v_mode_name,
                        'session_status', v_status,
                        'result_type', v_result,
                        'points', v_points)
        );
    END LOOP;
    CLOSE c_sessions;
    SET v_cursor_open = FALSE;
    SELECT p_player_id AS Player_ID, v_history AS Session_History;
END//
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 11
Program 2 SQL: Player Achievement History Cursor
Complete definition extracted from Memory_Master_Phase4_Stored_Programs.sql.
DELIMITER //
CREATE PROCEDURE sp_p4_cursor_achievement_history(IN p_player_id INT)
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_cursor_open BOOLEAN DEFAULT FALSE;
    DECLARE v_achievement_id INT;
    DECLARE v_name VARCHAR(100);
    DECLARE v_earned_date DATETIME;
    DECLARE v_history JSON DEFAULT JSON_ARRAY();
    DECLARE c_achievements CURSOR FOR
        SELECT a.Achievement_ID, a.Achievement_Name, pa.Earned_Date
          FROM Player_Achievement pa
          JOIN Achievement a ON a.Achievement_ID = pa.Achievement_ID
         WHERE pa.Player_ID = p_player_id
         ORDER BY pa.Earned_Date, a.Achievement_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = TRUE;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        IF v_cursor_open THEN
            CLOSE c_achievements;
            SET v_cursor_open = FALSE;
        END IF;
        RESIGNAL;
    END;
    IF NOT EXISTS (SELECT 1 FROM Player WHERE Player_ID = p_player_id) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Player does not exist.';
    END IF;
    OPEN c_achievements;
    SET v_cursor_open = TRUE;
    achievement_loop: LOOP
        FETCH c_achievements INTO v_achievement_id, v_name, v_earned_date;
        IF v_done THEN
            LEAVE achievement_loop;
        END IF;
        SET v_history = JSON_ARRAY_APPEND(
            v_history, '$',
            JSON_OBJECT('achievement_id', v_achievement_id,
                        'achievement_name', v_name,
                        'earned_date', v_earned_date)
        );
    END LOOP;
    CLOSE c_achievements;
    SET v_cursor_open = FALSE;
    SELECT p_player_id AS Player_ID, v_history AS Achievement_History;
END//
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 14
Program 3 SQL: Player Performance Report Procedure
Complete definition extracted from Memory_Master_Phase4_Stored_Programs.sql.
DELIMITER //
CREATE PROCEDURE sp_p4_player_performance_report(
    IN p_player_id INT,
    OUT p_total_sessions INT,
    OUT p_completed_sessions INT,
    OUT p_wins INT,
    OUT p_total_points BIGINT,
    OUT p_win_rate DECIMAL(5,2)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Player WHERE Player_ID = p_player_id) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Player does not exist';
    END IF;
    SELECT COUNT(DISTINCT gs.Session_ID),
           COUNT(DISTINCT CASE WHEN gs.Session_Status = 'Completed'
                               THEN gs.Session_ID END),
           COUNT(DISTINCT CASE WHEN gs.Session_Status = 'Completed'
                                    AND gr.Result_Type = 'Win'
                               THEN gs.Session_ID END),
           COALESCE(SUM(sc.Points), 0),
           fn_p4_player_win_rate(p_player_id)
      INTO p_total_sessions, p_completed_sessions, p_wins,
           p_total_points, p_win_rate
      FROM Game_Session gs
      LEFT JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
      LEFT JOIN Score sc ON sc.Session_ID = gs.Session_ID
     WHERE gs.Player_ID = p_player_id;
END//
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 17
Program 4 SQL: Transactional Session Result Procedure (part 1 of
2)
The two code pages together show the complete definition; line order matches the delivered SQL file.
Definition, validation and first branch
DELIMITER //
CREATE PROCEDURE sp_p4_set_session_result(
    IN p_session_id INT,
    IN p_result_type VARCHAR(20),
    IN p_points INT
)
BEGIN
    DECLARE v_status VARCHAR(20) DEFAULT NULL;
    DECLARE v_score_count INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    SELECT Session_Status INTO v_status
      FROM Game_Session
     WHERE Session_ID = p_session_id
     FOR UPDATE;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Game session does not exist';
    END IF;
    IF p_result_type IS NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Result type cannot be NULL';
    END IF;
    SELECT COUNT(*) INTO v_score_count
      FROM Score WHERE Session_ID = p_session_id;
    IF v_status = 'Completed' THEN
        IF p_points IS NULL THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Completed sessions require non-NULL points';
        END IF;
        IF p_points < 0 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Points cannot be negative';
        END IF;
        IF p_result_type NOT IN ('Win', 'Loss') THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Completed sessions require Win or Loss';
        END IF;
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 18
Program 4 SQL: Transactional Session Result Procedure (part 2 of
2)
Continuation of the same stored procedure; includes commit and completion output.
UPDATE Game_Result
           SET Result_Type = p_result_type,
               Description = CONCAT('Outcome recorded by Phase 4 procedure: ', p_result_type)
         WHERE Session_ID = p_session_id;
        IF v_score_count > 0 THEN
            UPDATE Score
               SET Points = p_points,
                   Performance_Level = CASE
                       WHEN p_points >= 800 THEN 'Advanced'
                       WHEN p_points >= 500 THEN 'Intermediate'
                       ELSE 'Beginner'
                   END
             WHERE Session_ID = p_session_id;
        ELSE
            INSERT INTO Score (Session_ID, Points, Performance_Level)
            VALUES (p_session_id, p_points,
                    CASE WHEN p_points >= 800 THEN 'Advanced'
                         WHEN p_points >= 500 THEN 'Intermediate'
                         ELSE 'Beginner' END);
        END IF;
    ELSE
        IF p_result_type <> 'Incomplete' OR p_points IS NOT NULL THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'In-progress or abandoned sessions must remain Incomplete and have no score';
        END IF;
        IF v_score_count > 0 THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'An incomplete session cannot retain a score';
        END IF;
        UPDATE Game_Result
           SET Result_Type = 'Incomplete',
               Description = 'Session is not completed.'
         WHERE Session_ID = p_session_id;
    END IF;
    COMMIT;
    SELECT p_session_id AS Session_ID, 'UPDATED' AS Procedure_Status;
END//
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 21
Program 5 SQL: Player Win Rate Function
Complete definition extracted from Memory_Master_Phase4_Stored_Programs.sql.
DELIMITER //
CREATE FUNCTION fn_p4_player_win_rate(p_player_id INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_rate DECIMAL(5,2) DEFAULT 0.00;
    IF NOT EXISTS (SELECT 1 FROM Player WHERE Player_ID = p_player_id) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Player does not exist.';
    END IF;
    SELECT COALESCE(
               ROUND(100.0 * SUM(
                   CASE WHEN gs.Session_Status = 'Completed'
                              AND gr.Result_Type = 'Win' THEN 1 ELSE 0 END
               ) / NULLIF(SUM(
                   CASE WHEN gs.Session_Status = 'Completed' THEN 1 ELSE 0 END
               ), 0), 2),
               0.00
           )
      INTO v_rate
      FROM Game_Session gs
      LEFT JOIN Game_Result gr ON gr.Session_ID = gs.Session_ID
     WHERE gs.Player_ID = p_player_id;
    RETURN v_rate;
END//
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 22
Program 5 Execution and Use
Execution command
SELECT fn_p4_player_win_rate(101), fn_p4_player_win_rate(999999);
Observed output from the isolated MySQL 8.0.46 test run
Observed: baseline player 101 = 100.00%; valid player 1901 with no sessions = 0.00%; after
disposable Win and Loss records, player 1901 = 50.00%. Unknown player 999999 raised SQLSTATE
45000.
Automation and usefulness
Embed directly in player lists and reports.
Screenshot status
[SCREENSHOT PLACEHOLDER - NOT CAPTURED] Program 5: Player Win Rate Function. Actual SQL
output is recorded in Memory_Master_Phase4_Execution_Log.txt; no screenshot is represented as
evidence.
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 23
Program 6: Player Average Score Function
Aim
Return the mean of the player’s recorded Score.Points values.
Need and justification
Average score complements the Phase 3 total-points function without redefining its existing behavior.
Working
The function joins sessions to Score, filters by Player_ID and returns a rounded average.
Exception handling
The function validates Player existence and signals SQLSTATE 45000 for an unknown ID. For a valid
player with no scored sessions, COALESCE returns 0.00; otherwise AVG uses only recorded scores.
Automation and usefulness
The program is callable or automatic at the point where its business event occurs. It can be embedded in
SELECT lists for profile displays and cohort comparisons.
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 24
Program 6 SQL: Player Average Score Function
Complete definition extracted from Memory_Master_Phase4_Stored_Programs.sql.
DELIMITER //
CREATE FUNCTION fn_p4_player_average_score(p_player_id INT)
RETURNS DECIMAL(10,2)
READS SQL DATA
BEGIN
    DECLARE v_average DECIMAL(10,2) DEFAULT 0.00;
    IF NOT EXISTS (SELECT 1 FROM Player WHERE Player_ID = p_player_id) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Player does not exist.';
    END IF;
    SELECT COALESCE(ROUND(AVG(sc.Points), 2), 0.00)
      INTO v_average
      FROM Game_Session gs
      JOIN Score sc ON sc.Session_ID = gs.Session_ID
     WHERE gs.Player_ID = p_player_id;
    RETURN v_average;
END//
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 25
Program 6 Execution and Use
Execution command
SELECT fn_p4_player_average_score(101), fn_p4_player_average_score(999999);
Observed output from the isolated MySQL 8.0.46 test run
Observed: baseline player 101 = 850.00; valid player 1901 with no scores = 0.00; after the disposable
450 and 375 scores, average = 412.50. Unknown player 999999 raised SQLSTATE 45000.
Automation and usefulness
Embed in score summaries and comparison queries.
Screenshot status
[SCREENSHOT PLACEHOLDER - NOT CAPTURED] Program 6: Player Average Score Function. Actual SQL
output is recorded in Memory_Master_Phase4_Execution_Log.txt; no screenshot is represented as
evidence.
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 27
Program 7 SQL: Scored Session Identity Trigger
Complete definition extracted from Memory_Master_Phase4_Stored_Programs.sql.
DELIMITER //
CREATE TRIGGER trg_p4_guard_session_identity_update
BEFORE UPDATE ON Game_Session
FOR EACH ROW
BEGIN
    IF (NEW.Player_ID <> OLD.Player_ID OR NEW.Mode_ID <> OLD.Mode_ID)
       AND EXISTS (SELECT 1 FROM Score WHERE Session_ID = OLD.Session_ID) THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Player and mode cannot change after a session is scored';
    END IF;
END//
MEMORY MASTER  |  DBMS PHASE 4
Applied Stored Programs in MySQL 8.0     •     Page 30
Program 8 SQL: Leaderboard Entry Reassignment Trigger
Complete definition extracted from Memory_Master_Phase4_Stored_Programs.sql.
DELIMITER //
CREATE TRIGGER trg_p4_guard_leaderboard_reassignment
BEFORE UPDATE ON Leaderboard_Entry
FOR EACH ROW
BEGIN
    IF NEW.Leaderboard_ID <> OLD.Leaderboard_ID THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'A recorded leaderboard entry cannot be reassigned';
    END IF;
END//
