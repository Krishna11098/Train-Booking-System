

-- Create Database
CREATE DATABASE IF NOT EXISTS dbms_proj;
USE dbms_proj;

-- Drop existing tables if they exist (for clean setup)
DROP TABLE IF EXISTS payments;
DROP TABLE IF EXISTS bookings;
DROP TABLE IF EXISTS trains;
DROP TABLE IF EXISTS railways;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS audit_log;
DROP TABLE IF EXISTS revenue_stats;
DROP TABLE IF EXISTS user_activity_log;
DROP TABLE IF EXISTS train_maintenance;

-- Create Users Table
CREATE TABLE users (
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    phone_number VARCHAR(15),
    user_type ENUM('admin', 'user') DEFAULT 'user',
    loyalty_points INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Create Railways Table
CREATE TABLE railways (
    railway_id INT PRIMARY KEY AUTO_INCREMENT,
    railway_name VARCHAR(100) NOT NULL,
    railway_code VARCHAR(5) UNIQUE NOT NULL,
    contact_number VARCHAR(15),
    email VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE
);

-- Create Trains Table
CREATE TABLE trains (
    train_id INT PRIMARY KEY AUTO_INCREMENT,
    train_number VARCHAR(10) UNIQUE NOT NULL,
    train_name VARCHAR(100) NOT NULL,
    railway_id INT,
    source_station VARCHAR(50) NOT NULL,
    destination_station VARCHAR(50) NOT NULL,
    departure_time DATETIME NOT NULL,
    arrival_time DATETIME NOT NULL,
    total_seats INT NOT NULL,
    available_seats INT NOT NULL,
    base_fare DECIMAL(10,2) NOT NULL,
    train_status ENUM('scheduled', 'delayed', 'cancelled', 'completed') DEFAULT 'scheduled',
    train_type VARCHAR(50) DEFAULT 'Express',
    created_by INT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (railway_id) REFERENCES railways(railway_id),
    FOREIGN KEY (created_by) REFERENCES users(user_id)
);

-- Create Bookings Table
CREATE TABLE bookings (
    booking_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    train_id INT,
    booking_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    passengers_count INT NOT NULL,
    total_amount DECIMAL(10,2) NOT NULL,
    booking_status ENUM('confirmed', 'pending', 'cancelled', 'completed') DEFAULT 'confirmed',
    payment_status ENUM('pending', 'completed', 'failed', 'refunded') DEFAULT 'pending',
    pnr_number VARCHAR(10) UNIQUE NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (train_id) REFERENCES trains(train_id)
);

-- Create Payments Table
CREATE TABLE payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    booking_id INT,
    payment_amount DECIMAL(10,2) NOT NULL,
    payment_method ENUM('credit_card', 'debit_card', 'upi', 'net_banking') NOT NULL,
    payment_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    transaction_id VARCHAR(100) UNIQUE,
    payment_status ENUM('pending', 'completed', 'failed', 'refunded') DEFAULT 'pending',
    FOREIGN KEY (booking_id) REFERENCES bookings(booking_id)
);

-- Create Audit Log Table for Triggers
CREATE TABLE audit_log (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    table_name VARCHAR(50) NOT NULL,
    action_type ENUM('INSERT', 'UPDATE', 'DELETE') NOT NULL,
    record_id INT NOT NULL,
    old_data JSON,
    new_data JSON,
    changed_by INT,
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Create Revenue Statistics Table
CREATE TABLE revenue_stats (
    stat_id INT PRIMARY KEY AUTO_INCREMENT,
    train_id INT,
    total_bookings INT DEFAULT 0,
    total_revenue DECIMAL(15,2) DEFAULT 0,
    avg_booking_amount DECIMAL(10,2) DEFAULT 0,
    last_updated DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (train_id) REFERENCES trains(train_id)
);

-- Create User Activity Log Table
CREATE TABLE user_activity_log (
    activity_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    activity_type VARCHAR(50) NOT NULL,
    description TEXT,
    activity_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- Create Train Maintenance Table
CREATE TABLE train_maintenance (
    maintenance_id INT PRIMARY KEY AUTO_INCREMENT,
    train_id INT,
    maintenance_type VARCHAR(50) NOT NULL,
    description TEXT,
    scheduled_date DATETIME,
    status ENUM('scheduled', 'in_progress', 'completed') DEFAULT 'scheduled',
    FOREIGN KEY (train_id) REFERENCES trains(train_id)
);

-- =============================================
-- STORED PROCEDURES WITH CURSORS
-- =============================================

DELIMITER //

-- Procedure 1: Generate Revenue Report using Cursor (CURSOR 1)
CREATE PROCEDURE GenerateRevenueReport(IN p_railway_id INT)
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_train_id INT;
    DECLARE v_train_number VARCHAR(10);
    DECLARE v_train_name VARCHAR(100);
    DECLARE v_total_bookings INT;
    DECLARE v_total_revenue DECIMAL(15,2);
    DECLARE v_avg_revenue DECIMAL(10,2);
    
    -- CURSOR 1: Train cursor for revenue calculation
    DECLARE train_cursor CURSOR FOR 
        SELECT t.train_id, t.train_number, t.train_name
        FROM trains t
        WHERE t.railway_id = p_railway_id;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    -- Temporary table for results
    DROP TEMPORARY TABLE IF EXISTS temp_revenue_report;
    CREATE TEMPORARY TABLE temp_revenue_report (
        train_id INT,
        train_number VARCHAR(10),
        train_name VARCHAR(100),
        total_bookings INT,
        total_revenue DECIMAL(15,2),
        avg_revenue_per_booking DECIMAL(10,2)
    );
    
    OPEN train_cursor;
    
    read_loop: LOOP
        FETCH train_cursor INTO v_train_id, v_train_number, v_train_name;
        IF done THEN
            LEAVE read_loop;
        END IF;
        
        -- Calculate revenue statistics for each train
        SELECT 
            COUNT(*),
            COALESCE(SUM(total_amount), 0),
            COALESCE(AVG(total_amount), 0)
        INTO v_total_bookings, v_total_revenue, v_avg_revenue
        FROM bookings 
        WHERE train_id = v_train_id AND booking_status != 'cancelled';
        
        -- Insert into temporary table
        INSERT INTO temp_revenue_report 
        VALUES (v_train_id, v_train_number, v_train_name, v_total_bookings, v_total_revenue, v_avg_revenue);
        
    END LOOP;
    
    CLOSE train_cursor;
    
    -- Display results
    SELECT * FROM temp_revenue_report ORDER BY total_revenue DESC;
    
END //

-- Procedure 2: User Activity Analysis using Cursor (CURSOR 2)
CREATE PROCEDURE AnalyzeUserActivity()
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_user_id INT;
    DECLARE v_username VARCHAR(50);
    DECLARE v_total_bookings INT;
    DECLARE v_total_spent DECIMAL(15,2);
    DECLARE v_activity_level VARCHAR(20);
    
    -- CURSOR 2: User activity cursor
    DECLARE user_cursor CURSOR FOR 
        SELECT u.user_id, u.username
        FROM users u
        WHERE u.user_type = 'user' AND u.is_active = TRUE;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    -- Temporary table for results
    DROP TEMPORARY TABLE IF EXISTS temp_user_activity;
    CREATE TEMPORARY TABLE temp_user_activity (
        user_id INT,
        username VARCHAR(50),
        total_bookings INT,
        total_amount_spent DECIMAL(15,2),
        activity_level VARCHAR(20),
        analysis_date DATETIME
    );
    
    OPEN user_cursor;
    
    user_loop: LOOP
        FETCH user_cursor INTO v_user_id, v_username;
        IF done THEN
            LEAVE user_loop;
        END IF;
        
        -- Get user booking statistics
        SELECT 
            COUNT(*),
            COALESCE(SUM(total_amount), 0)
        INTO v_total_bookings, v_total_spent
        FROM bookings 
        WHERE user_id = v_user_id AND booking_status != 'cancelled';
        
        -- Determine activity level
        IF v_total_bookings >= 10 THEN
            SET v_activity_level = 'Very High';
        ELSEIF v_total_bookings >= 5 THEN
            SET v_activity_level = 'High';
        ELSEIF v_total_bookings >= 2 THEN
            SET v_activity_level = 'Medium';
        ELSEIF v_total_bookings = 1 THEN
            SET v_activity_level = 'Low';
        ELSE
            SET v_activity_level = 'Inactive';
        END IF;
        
        -- Insert into temporary table
        INSERT INTO temp_user_activity 
        VALUES (v_user_id, v_username, v_total_bookings, v_total_spent, v_activity_level, NOW());
        
    END LOOP;
    
    CLOSE user_cursor;
    
    -- Display results
    SELECT * FROM temp_user_activity ORDER BY total_amount_spent DESC;
    
END //

-- Procedure 3: Train Maintenance Scheduler using Cursor (CURSOR 3)
CREATE PROCEDURE ScheduleTrainMaintenance()
BEGIN
    DECLARE done INT DEFAULT FALSE;
    DECLARE v_train_id INT;
    DECLARE v_train_number VARCHAR(10);
    DECLARE v_train_name VARCHAR(100);
    DECLARE v_last_departure DATETIME;
    DECLARE v_total_journeys INT;
    DECLARE v_maintenance_type VARCHAR(50);
    DECLARE v_scheduled_date DATETIME;
    
    -- CURSOR 3: Train maintenance cursor
    DECLARE maintenance_cursor CURSOR FOR 
        SELECT 
            t.train_id, 
            t.train_number, 
            t.train_name,
            MAX(b.booking_date) as last_departure,
            COUNT(b.booking_id) as total_journeys
        FROM trains t
        LEFT JOIN bookings b ON t.train_id = b.train_id 
            AND b.booking_status != 'cancelled'
        GROUP BY t.train_id, t.train_number, t.train_name;
    
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;
    
    -- Temporary table for results
    DROP TEMPORARY TABLE IF EXISTS temp_maintenance_schedule;
    CREATE TEMPORARY TABLE temp_maintenance_schedule (
        train_id INT,
        train_number VARCHAR(10),
        train_name VARCHAR(100),
        total_journeys INT,
        maintenance_type VARCHAR(50),
        scheduled_date DATETIME,
        recommendation TEXT
    );
    
    OPEN maintenance_cursor;
    
    maintenance_loop: LOOP
        FETCH maintenance_cursor INTO v_train_id, v_train_number, v_train_name, v_last_departure, v_total_journeys;
        IF done THEN
            LEAVE maintenance_loop;
        END IF;
        
        -- Determine maintenance type based on journey count
        IF v_total_journeys >= 50 THEN
            SET v_maintenance_type = 'Major Overhaul';
            SET v_scheduled_date = DATE_ADD(COALESCE(v_last_departure, NOW()), INTERVAL 7 DAY);
        ELSEIF v_total_journeys >= 20 THEN
            SET v_maintenance_type = 'Routine Maintenance';
            SET v_scheduled_date = DATE_ADD(COALESCE(v_last_departure, NOW()), INTERVAL 14 DAY);
        ELSEIF v_total_journeys >= 5 THEN
            SET v_maintenance_type = 'Inspection';
            SET v_scheduled_date = DATE_ADD(COALESCE(v_last_departure, NOW()), INTERVAL 30 DAY);
        ELSE
            SET v_maintenance_type = 'No Maintenance Needed';
            SET v_scheduled_date = NULL;
        END IF;
        
        -- Insert into temporary table
        INSERT INTO temp_maintenance_schedule 
        VALUES (
            v_train_id, 
            v_train_number, 
            v_train_name, 
            v_total_journeys, 
            v_maintenance_type, 
            v_scheduled_date,
            CONCAT('Train ', v_train_number, ' has completed ', v_total_journeys, ' journeys. ', v_maintenance_type, ' recommended.')
        );
        
        -- Insert into actual maintenance table if maintenance is needed
        IF v_maintenance_type != 'No Maintenance Needed' AND v_scheduled_date IS NOT NULL THEN
            INSERT INTO train_maintenance (train_id, maintenance_type, description, scheduled_date, status)
            VALUES (
                v_train_id,
                v_maintenance_type,
                CONCAT('Scheduled ', LOWER(v_maintenance_type), ' for train ', v_train_number),
                v_scheduled_date,
                'scheduled'
            );
        END IF;
        
    END LOOP;
    
    CLOSE maintenance_cursor;
    
    -- Display results
    SELECT * FROM temp_maintenance_schedule;
    
END //

-- Procedure 4: Book Tickets with Validation (Original procedure)
CREATE PROCEDURE BookTrainTickets(
    IN p_user_id INT,
    IN p_train_id INT,
    IN p_passengers_count INT,
    IN p_payment_method ENUM('credit_card', 'debit_card', 'upi', 'net_banking'),
    OUT p_booking_id INT,
    OUT p_pnr_number VARCHAR(10),
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_available_seats INT;
    DECLARE v_base_fare DECIMAL(10,2);
    DECLARE v_total_amount DECIMAL(10,2);
    DECLARE v_train_status VARCHAR(20);
    DECLARE v_user_exists INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        GET DIAGNOSTICS CONDITION 1 @sqlstate = RETURNED_SQLSTATE, @errno = MYSQL_ERRNO, @text = MESSAGE_TEXT;
        SET p_message = CONCAT('Error: ', @errno, ' - ', @text);
        SET p_booking_id = NULL;
        SET p_pnr_number = NULL;
    END;

    START TRANSACTION;
    
    -- Check if user exists and is active
    SELECT COUNT(*) INTO v_user_exists FROM users WHERE user_id = p_user_id AND is_active = TRUE;
    IF v_user_exists = 0 THEN
        SET p_message = 'User not found or inactive';
        SET p_booking_id = NULL;
        SET p_pnr_number = NULL;
        ROLLBACK;
    ELSE
        -- Get train details
        SELECT available_seats, base_fare, train_status 
        INTO v_available_seats, v_base_fare, v_train_status
        FROM trains WHERE train_id = p_train_id;
        
        IF v_train_status != 'scheduled' THEN
            SET p_message = 'Train is not available for booking';
            SET p_booking_id = NULL;
            SET p_pnr_number = NULL;
            ROLLBACK;
        ELSEIF v_available_seats < p_passengers_count THEN
            SET p_message = CONCAT('Only ', v_available_seats, ' seats available');
            SET p_booking_id = NULL;
            SET p_pnr_number = NULL;
            ROLLBACK;
        ELSE
            -- Calculate total amount
            SET v_total_amount = v_base_fare * p_passengers_count;
            
            -- Generate PNR
            SET p_pnr_number = UPPER(SUBSTRING(MD5(RAND()), 1, 8));
            
            -- Create booking
            INSERT INTO bookings (user_id, train_id, passengers_count, total_amount, pnr_number)
            VALUES (p_user_id, p_train_id, p_passengers_count, v_total_amount, p_pnr_number);
            
            SET p_booking_id = LAST_INSERT_ID();
            
            -- Update available seats
            UPDATE trains 
            SET available_seats = available_seats - p_passengers_count 
            WHERE train_id = p_train_id;
            
            -- Create payment record
            INSERT INTO payments (booking_id, payment_amount, payment_method, transaction_id, payment_status)
            VALUES (p_booking_id, v_total_amount, p_payment_method, 
                   CONCAT('TXN', UNIX_TIMESTAMP(), FLOOR(RAND() * 10000)), 'completed');
            
            -- Update booking payment status
            UPDATE bookings SET payment_status = 'completed' WHERE booking_id = p_booking_id;
            
            -- Add loyalty points
            UPDATE users SET loyalty_points = loyalty_points + (p_passengers_count * 10) WHERE user_id = p_user_id;
            
            -- Log user activity
            INSERT INTO user_activity_log (user_id, activity_type, description)
            VALUES (p_user_id, 'BOOKING', CONCAT('Booked ', p_passengers_count, ' tickets on train ', p_train_id));
            
            SET p_message = 'Booking successful';
            COMMIT;
        END IF;
    END IF;
END //

-- =============================================
-- FUNCTIONS
-- =============================================

-- Function 1: Calculate User Loyalty Level
CREATE FUNCTION GetUserLoyaltyLevel(p_user_id INT) 
RETURNS VARCHAR(20)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_points INT;
    DECLARE v_level VARCHAR(20);
    
    SELECT COALESCE(loyalty_points, 0) INTO v_points 
    FROM users WHERE user_id = p_user_id;
    
    IF v_points >= 1000 THEN
        SET v_level = 'Platinum';
    ELSEIF v_points >= 500 THEN
        SET v_level = 'Gold';
    ELSEIF v_points >= 100 THEN
        SET v_level = 'Silver';
    ELSE
        SET v_level = 'Bronze';
    END IF;
    
    RETURN v_level;
END //

-- Function 2: Calculate Train Occupancy Percentage
CREATE FUNCTION GetTrainOccupancy(p_train_id INT) 
RETURNS DECIMAL(5,2)
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_total_seats INT;
    DECLARE v_available_seats INT;
    DECLARE v_occupancy DECIMAL(5,2);
    
    SELECT total_seats, available_seats 
    INTO v_total_seats, v_available_seats
    FROM trains WHERE train_id = p_train_id;
    
    IF v_total_seats > 0 THEN
        SET v_occupancy = ((v_total_seats - v_available_seats) / v_total_seats) * 100;
    ELSE
        SET v_occupancy = 0;
    END IF;
    
    RETURN v_occupancy;
END //

-- Function 3: Validate PNR Number
CREATE FUNCTION ValidatePNR(p_pnr_number VARCHAR(10)) 
RETURNS BOOLEAN
READS SQL DATA
DETERMINISTIC
BEGIN
    DECLARE v_exists INT;
    
    SELECT COUNT(*) INTO v_exists 
    FROM bookings 
    WHERE pnr_number = p_pnr_number AND booking_status != 'cancelled';
    
    RETURN v_exists > 0;
END //

-- =============================================
-- TRIGGERS
-- =============================================

-- Trigger 1: Audit trigger for bookings table
CREATE TRIGGER audit_booking_changes
    AFTER UPDATE ON bookings
    FOR EACH ROW
BEGIN
    IF OLD.booking_status != NEW.booking_status OR OLD.payment_status != NEW.payment_status THEN
        INSERT INTO audit_log (table_name, action_type, record_id, old_data, new_data)
        VALUES (
            'bookings', 
            'UPDATE', 
            NEW.booking_id,
            JSON_OBJECT(
                'old_booking_status', OLD.booking_status,
                'old_payment_status', OLD.payment_status,
                'old_total_amount', OLD.total_amount
            ),
            JSON_OBJECT(
                'new_booking_status', NEW.booking_status,
                'new_payment_status', NEW.payment_status,
                'new_total_amount', NEW.total_amount
            )
        );
    END IF;
END //

-- Trigger 2: Update revenue stats after booking
CREATE TRIGGER update_revenue_stats
    AFTER INSERT ON bookings
    FOR EACH ROW
BEGIN
    DECLARE existing_stat INT;
    
    IF NEW.booking_status != 'cancelled' THEN
        SELECT COUNT(*) INTO existing_stat 
        FROM revenue_stats 
        WHERE train_id = NEW.train_id;
        
        IF existing_stat > 0 THEN
            UPDATE revenue_stats 
            SET total_bookings = total_bookings + 1,
                total_revenue = total_revenue + NEW.total_amount,
                avg_booking_amount = total_revenue / total_bookings,
                last_updated = NOW()
            WHERE train_id = NEW.train_id;
        ELSE
            INSERT INTO revenue_stats (train_id, total_bookings, total_revenue, avg_booking_amount)
            VALUES (NEW.train_id, 1, NEW.total_amount, NEW.total_amount);
        END IF;
    END IF;
END //

-- Trigger 3: Prevent overbooking
CREATE TRIGGER prevent_overbooking
    BEFORE UPDATE ON trains
    FOR EACH ROW
BEGIN
    IF NEW.available_seats < 0 THEN
        SIGNAL SQLSTATE '45000' 
        SET MESSAGE_TEXT = 'Cannot have negative available seats. Overbooking not allowed.';
    END IF;
END //

DELIMITER ;

-- =============================================
-- SAMPLE DATA INSERTION
-- =============================================

-- Insert Users
INSERT INTO users (username, email, password_hash, first_name, last_name, phone_number, user_type) VALUES
('admin', 'admin@railway.com', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'System', 'Admin', '9876543210', 'admin'),
('john_doe', 'john@example.com', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'John', 'Doe', '9876543211', 'user'),
('jane_smith', 'jane@example.com', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Jane', 'Smith', '9876543212', 'user'),
('bob_wilson', 'bob@example.com', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Bob', 'Wilson', '9876543213', 'user'),
('alice_brown', 'alice@example.com', '$2b$12$EixZaYVK1fsbw1ZfbX3OXePaWxn96p36WQoeG6Lruj3vjPGga31lW', 'Alice', 'Brown', '9876543214', 'user');

-- Insert Railways
INSERT INTO railways (railway_name, railway_code, contact_number, email) VALUES
('Indian Railways', 'IR', '139', 'contact@indianrailways.gov.in'),
('Metro Railway', 'MR', '18002001910', 'support@metrorailway.in'),
('Regional Railway', 'RR', '9876543210', 'info@regionalrailway.in');

-- Insert Trains
INSERT INTO trains (train_number, train_name, railway_id, source_station, destination_station, departure_time, arrival_time, total_seats, available_seats, base_fare, train_type, created_by) VALUES
('12301', 'Rajdhani Express', 1, 'New Delhi', 'Mumbai Central', NOW() + INTERVAL 1 DAY, NOW() + INTERVAL 1 DAY + INTERVAL 16 HOUR, 400, 400, 1500.00, 'Superfast', 1),
('12622', 'Tamil Nadu Express', 1, 'New Delhi', 'Chennai Central', NOW() + INTERVAL 2 DAY, NOW() + INTERVAL 2 DAY + INTERVAL 8 HOUR, 350, 350, 1200.00, 'Express', 1),
('12430', 'Shatabdi Express', 1, 'Bangalore', 'Chennai', NOW() + INTERVAL 3 DAY, NOW() + INTERVAL 3 DAY + INTERVAL 5 HOUR, 300, 300, 800.00, 'Superfast', 1),
('14002', 'Deccan Queen', 2, 'Pune', 'Mumbai', NOW() + INTERVAL 1 DAY + INTERVAL 4 HOUR, NOW() + INTERVAL 1 DAY + INTERVAL 8 HOUR, 250, 250, 600.00, 'Express', 1),
('11003', 'Chennai Mail', 1, 'Mumbai', 'Chennai', NOW() + INTERVAL 4 DAY, NOW() + INTERVAL 4 DAY + INTERVAL 12 HOUR, 500, 500, 900.00, 'Mail', 1);

-- =============================================
-- SAMPLE TESTING OF ALL CURSORS
-- =============================================

-- Test 1: Create some bookings first
CALL BookTrainTickets(2, 1, 2, 'credit_card', @booking_id1, @pnr1, @message1);
SELECT @booking_id1, @pnr1, @message1;

CALL BookTrainTickets(3, 1, 1, 'upi', @booking_id2, @pnr2, @message2);
SELECT @booking_id2, @pnr2, @message2;

CALL BookTrainTickets(4, 2, 3, 'debit_card', @booking_id3, @pnr3, @message3);
SELECT @booking_id3, @pnr3, @message3;

CALL BookTrainTickets(5, 3, 2, 'net_banking', @booking_id4, @pnr4, @message4);
SELECT @booking_id4, @pnr4, @message4;

CALL BookTrainTickets(2, 2, 4, 'credit_card', @booking_id5, @pnr5, @message5);
SELECT @booking_id5, @pnr5, @message5;

-- Test 2: CURSOR 1 - Generate Revenue Report
SELECT '=== TESTING CURSOR 1: Revenue Report ===' as test_description;
CALL GenerateRevenueReport(1);

-- Test 3: CURSOR 2 - User Activity Analysis
SELECT '=== TESTING CURSOR 2: User Activity Analysis ===' as test_description;
CALL AnalyzeUserActivity();

-- Test 4: CURSOR 3 - Train Maintenance Scheduler
SELECT '=== TESTING CURSOR 3: Train Maintenance Scheduler ===' as test_description;
CALL ScheduleTrainMaintenance();

-- Test 5: Check maintenance records created by cursor
SELECT '=== Maintenance Records Created ===' as test_description;
SELECT * FROM train_maintenance;

-- Test 6: Test Functions
SELECT '=== Testing Functions ===' as test_description;
SELECT 
    user_id, 
    username, 
    loyalty_points,
    GetUserLoyaltyLevel(user_id) as loyalty_level
FROM users;

SELECT 
    train_id,
    train_number,
    total_seats,
    available_seats,
    GetTrainOccupancy(train_id) as occupancy_percentage
FROM trains;

-- Test 7: Test Triggers by checking audit log
SELECT '=== Testing Triggers - Audit Log ===' as test_description;
SELECT * FROM audit_log;

-- Test 8: Test Triggers - Revenue Stats
SELECT '=== Testing Triggers - Revenue Stats ===' as test_description;
SELECT * FROM revenue_stats;

-- Test 9: Test Error Handling with Trigger
SELECT '=== Testing Overbooking Prevention Trigger ===' as test_description;
-- This should fail due to trigger
UPDATE trains SET available_seats = -10 WHERE train_id = 1;

-- Test 10: Final State Check
SELECT '=== FINAL SYSTEM STATE ===' as status;

SELECT 'Users and Loyalty:' as info;
SELECT user_id, username, loyalty_points, GetUserLoyaltyLevel(user_id) as level FROM users;

SELECT 'Train Status:' as info;
SELECT train_id, train_number, available_seats, total_seats, GetTrainOccupancy(train_id) as occupancy FROM trains;

SELECT 'All Bookings:' as info;
SELECT b.booking_id, u.username, t.train_number, b.passengers_count, b.total_amount, b.booking_status 
FROM bookings b
JOIN users u ON b.user_id = u.user_id
JOIN trains t ON b.train_id = t.train_id;

SELECT 'All Cursors Tested Successfully!' as final_result;