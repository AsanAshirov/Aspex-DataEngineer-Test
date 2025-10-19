-- ============================================================
-- TEST ASSIGNMENT: Data Engineer Internship (Aspex Kz)
-- ============================================================

-- ========================================
-- 1. Улучшенная схема хранилища данных
-- ========================================

CREATE TABLE dbo.Bicycle (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Brand NVARCHAR(100) NOT NULL,
    RentPrice DECIMAL(10,2) NOT NULL
);

CREATE TABLE dbo.Client (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Passport NVARCHAR(20) NOT NULL UNIQUE,
    PhoneNumber NVARCHAR(20) NOT NULL,
    Country NVARCHAR(50) NOT NULL
);

CREATE TABLE dbo.Staff (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Name NVARCHAR(100) NOT NULL,
    Passport NVARCHAR(20) NOT NULL UNIQUE,
    HireDate DATE NOT NULL,
    Salary DECIMAL(10,2) DEFAULT 200000
);

CREATE TABLE dbo.Detail (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    Brand NVARCHAR(100) NOT NULL,
    Type NVARCHAR(50) NOT NULL,
    Name NVARCHAR(100) NOT NULL,
    Price DECIMAL(10,2) NOT NULL
);

CREATE TABLE dbo.DetailForBicycle (
    BicycleId INT NOT NULL,
    DetailId INT NOT NULL,
    FOREIGN KEY (BicycleId) REFERENCES dbo.Bicycle(Id),
    FOREIGN KEY (DetailId) REFERENCES dbo.Detail(Id),
    PRIMARY KEY (BicycleId, DetailId)
);

CREATE TABLE dbo.ServiceBook (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    BicycleId INT NOT NULL,
    DetailId INT NOT NULL,
    ServiceDate DATE NOT NULL,
    ServicePrice DECIMAL(10,2) NOT NULL,
    StaffId INT NOT NULL,
    FOREIGN KEY (BicycleId) REFERENCES dbo.Bicycle(Id),
    FOREIGN KEY (StaffId) REFERENCES dbo.Staff(Id),
    FOREIGN KEY (DetailId) REFERENCES dbo.Detail(Id)
);

CREATE TABLE dbo.RentBook (
    Id INT IDENTITY(1,1) PRIMARY KEY,
    RentDate DATE NOT NULL,
    RentTime INT NOT NULL,
    Paid BIT NOT NULL,
    BicycleId INT NOT NULL,
    ClientId INT NOT NULL,
    StaffId INT NOT NULL,
    FOREIGN KEY (BicycleId) REFERENCES dbo.Bicycle(Id),
    FOREIGN KEY (StaffId) REFERENCES dbo.Staff(Id),
    FOREIGN KEY (ClientId) REFERENCES dbo.Client(Id)
);

-- ========================================
-- 2. Генерация тестовых данных
-- ========================================

INSERT INTO dbo.Bicycle (Brand, RentPrice)
VALUES ('Trek', 1500), ('Giant', 1800), ('Merida', 1300), ('Cube', 2000), ('Scott', 1700);

INSERT INTO dbo.Client (Name, Passport, PhoneNumber, Country)
VALUES ('Ivan', 'AB123456', '+77011234567', 'Kazakhstan'),
       ('Aruzhan', 'CD654321', '+77021234567', 'Kazakhstan'),
       ('John', 'EF789012', '+14151234567', 'USA');

INSERT INTO dbo.Staff (Name, Passport, HireDate, Salary)
VALUES ('Daniyar', 'ST001', '2023-05-01', 200000),
       ('Elena', 'ST002', '2024-04-01', 220000),
       ('Rustam', 'ST003', '2025-01-15', 210000);

INSERT INTO dbo.Detail (Brand, Type, Name, Price)
VALUES ('Trek', 'Chain', 'Shimano CN-HG95', 15000),
       ('Giant', 'Brake', 'Tektro HD-M275', 12000),
       ('Merida', 'Wheel', 'WTB ST i23', 30000);

INSERT INTO dbo.DetailForBicycle (BicycleId, DetailId)
VALUES (1,1), (2,2), (3,3);

INSERT INTO dbo.ServiceBook (BicycleId, DetailId, ServiceDate, ServicePrice, StaffId)
VALUES (1,1,'2025-10-01',5000,1),
       (2,2,'2025-10-03',7000,2),
       (3,3,'2025-10-10',6000,3);

INSERT INTO dbo.RentBook (RentDate, RentTime, Paid, BicycleId, ClientId, StaffId)
VALUES ('2025-10-05',3,1,1,1,1),
       ('2025-10-06',2,1,2,2,2),
       ('2025-10-07',5,1,3,3,3);

-- ========================================
-- 3. Аналитические запросы (5 шт)
-- ========================================

-- 1️⃣ Топ-5 самых прибыльных велосипедов
SELECT TOP 5
    b.Brand,
    SUM(r.RentTime * b.RentPrice) AS TotalRentIncome,
    ISNULL(SUM(s.ServicePrice), 0) AS TotalRepairCost,
    SUM(r.RentTime * b.RentPrice) - ISNULL(SUM(s.ServicePrice),0) AS Profit
FROM Bicycle b
LEFT JOIN RentBook r ON b.Id = r.BicycleId
LEFT JOIN ServiceBook s ON b.Id = s.BicycleId
GROUP BY b.Brand
ORDER BY Profit DESC;

-- 2️⃣ Количество аренд по странам клиентов
SELECT c.Country, COUNT(r.Id) AS RentCount
FROM Client c
JOIN RentBook r ON c.Id = r.ClientId
GROUP BY c.Country;

-- 3️⃣ Средняя стоимость ремонта по сотрудникам
SELECT st.Name AS StaffName, AVG(s.ServicePrice) AS AvgRepairCost
FROM ServiceBook s
JOIN Staff st ON s.StaffId = st.Id
GROUP BY st.Name;

-- 4️⃣ Выручка по месяцам
SELECT YEAR(r.RentDate) AS Year, MONTH(r.RentDate) AS Month,
       SUM(r.RentTime * b.RentPrice) AS MonthlyIncome
FROM RentBook r
JOIN Bicycle b ON r.BicycleId = b.Id
GROUP BY YEAR(r.RentDate), MONTH(r.RentDate)
ORDER BY Year, Month;

-- 5️⃣ ТОП сотрудников по общему доходу
SELECT st.Name AS StaffName,
       SUM(r.RentTime * b.RentPrice) + SUM(s.ServicePrice) AS TotalIncome
FROM Staff st
LEFT JOIN RentBook r ON st.Id = r.StaffId
LEFT JOIN Bicycle b ON r.BicycleId = b.Id
LEFT JOIN ServiceBook s ON st.Id = s.StaffId
GROUP BY st.Name
ORDER BY TotalIncome DESC;

-- ========================================
-- 4. Витрина премий сотрудников
-- ========================================

CREATE TABLE dbo.StaffBonus (
    Year INT,
    Month INT,
    StaffId INT,
    StaffName NVARCHAR(100),
    BonusAmount DECIMAL(12,2),
    LoadDate DATETIME DEFAULT GETDATE()
);

-- ========================================
-- 5. Хранимая процедура расчёта премий
-- ========================================

CREATE OR ALTER PROCEDURE dbo.LoadStaffBonus
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM dbo.StaffBonus WHERE Year = YEAR(GETDATE()) AND Month = MONTH(GETDATE());

    INSERT INTO dbo.StaffBonus (Year, Month, StaffId, StaffName, BonusAmount)
    SELECT
        YEAR(GETDATE()) AS Year,
        MONTH(GETDATE()) AS Month,
        st.Id AS StaffId,
        st.Name AS StaffName,
        SUM(
            (
                (ISNULL(r.RentTime * b.RentPrice,0) * 0.3) + 
                (ISNULL(s.ServicePrice,0) * 0.8)
            ) *
            CASE
                WHEN DATEDIFF(YEAR, st.HireDate, GETDATE()) < 1 THEN 1.05
                WHEN DATEDIFF(YEAR, st.HireDate, GETDATE()) < 2 THEN 1.10
                ELSE 1.15
            END
        ) AS BonusAmount
    FROM Staff st
    LEFT JOIN RentBook r ON st.Id = r.StaffId
    LEFT JOIN Bicycle b ON r.BicycleId = b.Id
    LEFT JOIN ServiceBook s ON st.Id = s.StaffId
    GROUP BY st.Id, st.Name, st.HireDate;
END;

-- ========================================
-- 6. Автоматизация ежедневной загрузки витрины
-- ========================================
-- 1. SQL Server Agent Job — запуск EXEC dbo.LoadStaffBonus ежедневно
-- 2. Windows Task Scheduler + sqlcmd
-- 3. Apache Airflow DAG (MsSqlOperator)
-- 4. Azure Data Factory pipeline
-- ========================================
