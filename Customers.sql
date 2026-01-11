CREATE DATABASE сustomers_transactions;
UPDATE customers SET Gender = NULL WHERE Gender ='';
UPDATE customers SET Age = NULL WHERE Age ='';
ALTER TABLE customers MODIFY AGE INT NULL;
SET SQL_SAFE_UPDATES = 0;
SET SQL_SAFE_UPDATES = 1;
SELECT * FROM customers;


CREATE TABLE transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL(10,3),
Sum_payment DECIMAL(10,2));


LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE transactions 
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';

SELECT * FROM transactions;

#1 Клиенты с непрерывными покупками

SELECT 
ROW_NUMBER() OVER (ORDER BY ID_client) AS 'No', ID_client
	FROM transactions
	WHERE date_new >= '2015-06-01' 
    AND date_new <= '2016-06-01'
GROUP BY ID_client
HAVING COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) = 13;

#2 Средний чек за весь период

SELECT 
    SUM(Sum_payment) / COUNT(*) AS Average_Check
FROM transactions
WHERE date_new >= '2015-06-01' 
    AND date_new <= '2016-06-01';
    
#3 Средняя сумма покупок за месяц

SELECT SUM(Sum_payment) AS Total_Revenue,
	COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) AS Count_Months,
	SUM(Sum_payment) / COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) AS Average_Monthly_Sales
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new <= '2016-06-01';

#4 количество всех операций по клиенту за период;

SELECT ID_client,
	COUNT(*) AS Total_operations
FROM transactions
WHERE date_new >= '2015-06-01'
	AND date_new <= '2016-06-01'
GROUP BY ID_client;

#5 средняя сумма чека в месяц(каждый месяц)

SELECT DATE_FORMAT(date_new, '%Y-%m') AS Month_Year,
    ROUND(AVG(Sum_payment), 2) AS Average_Check
FROM transactions
	WHERE date_new >= '2015-06-01' AND date_new <= '2016-06-01'
	GROUP BY DATE_FORMAT(date_new, '%Y-%m') 
ORDER BY Month_Year; 

#6 среднее количество операций в месяц

SELECT DATE_FORMAT(date_new, '%Y-%m') AS Month_Year,
    ROUND(COUNT(*) / COUNT(DISTINCT ID_client), 1) AS Avg_Operations_Per_Client
FROM transactions
	WHERE date_new >= '2015-06-01' AND date_new <= '2016-06-01'
	GROUP BY DATE_FORMAT(date_new, '%Y-%m')
	ORDER BY Month_Year;
    
#7 среднее количество клиентов, которые совершали операции

SELECT 
    DATE_FORMAT(date_new, '%Y-%m') AS Month_Year, 
    COUNT(DISTINCT ID_client) AS MAU 
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new <= '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY Month_Year;

#7 долю от общего количества операций за год и долю в месяц от общей суммы операций;

SELECT DATE_FORMAT(date_new, '%Y-%m') AS Month,
    COUNT(*) AS Month_Ops,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER(), 2) AS Share_Ops_Percent,
    SUM(Sum_payment) AS Month_Sum,
    ROUND(SUM(Sum_payment) * 100.0 / SUM(SUM(Sum_payment)) OVER(), 2) AS Share_Sum_Percent
FROM transactions
WHERE date_new >= '2015-06-01' AND date_new <= '2016-06-01'
GROUP BY DATE_FORMAT(date_new, '%Y-%m')
ORDER BY Month;

#8 	вывести % соотношение M/F/NA в каждом месяце с их долей затрат	

SELECT DATE_FORMAT(t.date_new, '%Y-%m') AS Month,
    COALESCE(c.Gender, 'NA') AS Gender_Group,
    COUNT(t.ID_client) AS Count_Ops,
    ROUND(COUNT(t.ID_client) * 100.0 / SUM(COUNT(t.ID_client)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')), 2) AS Ops_Percent,
    SUM(t.Sum_payment) AS Total_Sum,
    ROUND(SUM(t.Sum_payment) * 100.0 / SUM(SUM(t.Sum_payment)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')), 2) AS Sum_Percent
FROM transactions t
LEFT JOIN customers c ON t.ID_client = c.Id_client 
WHERE t.date_new >= '2015-06-01' AND t.date_new <= '2016-06-01'
GROUP BY 
    DATE_FORMAT(t.date_new, '%Y-%m'), 
    COALESCE(c.Gender, 'NA') 
    COALESCE(c.Gender, 'NA') 
ORDER BY Month, Gender_Group;

#9 возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %

SELECT 
    Quarter,
    Age_Group,
    Ops_Count,
    Total_Sum,
    Avg_Check,
    ROUND(Total_Sum * 100.0 / SUM(Total_Sum) OVER(PARTITION BY Quarter), 2) AS Share_Sum_Percent
FROM (SELECT 
        CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS Quarter,
        CASE 
            WHEN c.Age IS NULL THEN 'NA'
            ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
        END AS Age_Group,
        COUNT(t.ID_client) AS Ops_Count,
        SUM(t.Sum_payment) AS Total_Sum,
        ROUND(AVG(t.Sum_payment), 0) AS Avg_Check
    FROM transactions t
    LEFT JOIN customers c ON t.ID_client = c.Id_client
    WHERE t.date_new >= '2015-06-01' AND t.date_new <= '2016-06-01'
    GROUP BY CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)),
        CASE 
            WHEN c.Age IS NULL THEN 'NA'
            ELSE CONCAT(FLOOR(c.Age / 10) * 10, '-', FLOOR(c.Age / 10) * 10 + 9)
        END
) AS Subquery 
ORDER BY Quarter, Age_Group;

