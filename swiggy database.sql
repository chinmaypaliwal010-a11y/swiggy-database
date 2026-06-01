USE [swiggy database];

SELECT * from Swiggy_Data

--Data Validation & Cleaning
-- null check 
SELECT 
     SUM(CASE WHEN State IS NULL THEN 1 ELSE 0 END) AS null_state,
     SUM(CASE WHEN City IS NULL THEN 1 ELSE 0 END) AS null_city,
     SUM(CASE WHEN Order_Date IS NULL THEN 1 ELSE 0 END) AS null_order_date,
     SUM(CASE WHEN Restaurant_Name IS NULL THEN 1 ELSE 0 END) AS null_restaurant_name,
     SUM(CASE WHEN Location IS NULL THEN 1 ELSE 0 END) AS null_location,
     SUM(CASE WHEN Category IS NULL THEN 1 ELSE 0 END) AS null_category,
     SUM(CASE WHEN Dish_Name IS NULL THEN 1 ELSE 0 END) AS null_dish_name,
     SUM(CASE WHEN Price_INR IS NULL THEN 1 ELSE 0 END) AS null_price_inr,
     SUM(CASE WHEN Rating IS NULL THEN 1 ELSE 0 END) AS null_rating,
     SUM(CASE WHEN Rating_Count IS NULL THEN 1 ELSE 0 END) AS null_rating_count
 FROM Swiggy_Data;

 --Blank or empty string check

 SELECT *
 FROM Swiggy_Data
 WHERE 
 State = '' OR City = '' OR Restaurant_Name = '' OR Location = '' OR Category = '' OR Dish_Name = '';
 

 --Duplicate Detection

 SELECT 
 State, City, Order_Date, Restaurant_Name, Location, Category,
 Dish_Name, Price_INR, Rating, Rating_Count, COUNT(*) as CNT
 FROM Swiggy_Data
 GROUP BY
 State, City, Order_Date, Restaurant_Name, Location, Category,
 Dish_Name, Price_INR, Rating, Rating_Count
 HAVING COUNT(*) > 1;


--Delete Duplication

WITH CTE AS (
 SELECT *, ROW_NUMBER() Over (
 PARTITION BY State, City, Order_Date, Restaurant_Name, Location, Category,
 Dish_Name, Price_INR, Rating, Rating_Count
 ORDER BY (SELECT NULL)) AS rn
 FROM Swiggy_Data
 )
 DELETE FROM CTE WHERE rn > 1;


 --CREATING SCHEMA
 --DIMENSION TABLES
 --DATA TABLE
 CREATE TABLE Dim_Date (
 Date_ID INT IDENTITY(1,1) PRIMARY KEY,
 Full_Date DATE,
 Year INT,
 Month INT,
 Month_Name VARCHAR(20),
 Quarter INT,
 Day INT,
 Week INT
 )
 SELECT * from Dim_Date;

 --Dim_location
 CREATE TABLE Dim_Location (
 Location_ID INT IDENTITY(1,1) PRIMARY KEY,
 State VARCHAR(100),
 City VARCHAR(100),
 Location VARCHAR(200)
 );

 --Dim_Restaurant
 CREATE TABLE Dim_Restaurant (
 Restaurant_ID INT IDENTITY(1,1) PRIMARY KEY,
 Restaurant_Name VARCHAR(200)
 );
 

 --Dim_Category
 CREATE TABLE Dim_Category (
 Category_ID INT IDENTITY(1,1) PRIMARY KEY,
 Category VARCHAR(200)
 );

 --Dim_Dish
 CREATE TABLE Dim_Dish (
 Dish_ID INT IDENTITY(1,1) PRIMARY KEY,
 Dish_Name VARCHAR(200)
 );

 SELECT * from Swiggy_Data

 --Fact Table
 CREATE TABLE Fact_Swiggy_Data (
 Fact_ID INT IDENTITY(1,1) PRIMARY KEY,

 Date_ID INT,
 Price_INR Decimal(10,2),
 Rating Decimal(4,2),
 Rating_Count INT,

 Location_ID INT,
 Restaurant_ID INT,
 Category_ID INT,
 Dish_ID INT,

 FOREIGN KEY (Date_ID) REFERENCES Dim_Date(Date_ID),
 FOREIGN KEY (Location_ID) REFERENCES Dim_Location(Location_ID),
 FOREIGN KEY (Restaurant_ID) REFERENCES Dim_Restaurant(Restaurant_ID),
 FOREIGN KEY (Category_ID) REFERENCES Dim_Category(Category_ID),
 FOREIGN KEY (Dish_ID) REFERENCES Dim_Dish(Dish_ID)
 );


 SELECT * from Fact_Swiggy_Data


 --Insert data in tables
 --Dim_Date
 INSERT INTO Dim_Date (Full_Date, Year, Month, Month_Name, Quarter, Day, Week)
 SELECT DISTINCT 
        order_date,
        YEAR(order_date),
         MONTH(order_date),
         DATENAME(MONTH, order_date) ,
         DATEPART(QUARTER, order_date),
         DAY(order_date),
         DATEPART(WEEK, order_date)
              FROM Swiggy_Data
              WHERE order_date IS NOT NULL;

SELECT * from Dim_Date

--Dim_Location
INSERT INTO Dim_Location (State, City, Location)
SELECT DISTINCT 
State,
City,
Location
FROM Swiggy_Data;

SELECT * from Dim_Location;

--Dim_Restaurant
INSERT INTO Dim_Restaurant (Restaurant_Name)
SELECT DISTINCT
Restaurant_Name
FROM Swiggy_Data;

SELECT * from Dim_Restaurant;

--Dim_Category
INSERT INTO Dim_Category (Category)
SELECT DISTINCT
Category
FROM Swiggy_Data;

SELECT * from Dim_Category;

--Dim_Dish
INSERT INTO Dim_Dish (Dish_Name)
SELECT DISTINCT
Dish_Name
FROM Swiggy_Data;

SELECT * from Dim_Dish;


--fact table
USE [swiggy database];
INSERT INTO Fact_Swiggy_Data
(
Date_ID,
Price_INR,
Rating,
Rating_Count,
Location_ID,
Restaurant_ID,
Category_ID,
Dish_ID
)
select
dd.Date_ID,
s.Price_INR,
s.Rating,
s.Rating_Count,

dl.Location_ID,
dr.Restaurant_ID,
dc.Category_ID,
dish.Dish_ID

from dbo.Swiggy_Data s

join dim_date dd 
  on dd.full_date = s.order_date

join dim_location dl
on dl.state = s.state
and dl.city = s.city
and dl.location = s.location

join dim_restaurant dr
on dr.restaurant_name = s.restaurant_name

join dim_category dc
on dc.category = s.category

join dim_dish dish
on dish.dish_name = s.dish_name 

select * from Fact_Swiggy_Data


select top 150*
from Fact_Swiggy_Data f
join Dim_Date d on f.Date_ID = d.Date_ID
join Dim_Location l on f.Location_ID = l.Location_ID
join Dim_Restaurant r on f.Restaurant_ID = r.Restaurant_ID
join Dim_Category c on f.Category_ID = c.Category_ID
join Dim_Dish di on f.Dish_ID = di.Dish_ID

--KPI's
--Total Orders
SELECT COUNT(*) AS Total_Orders
FROM Fact_Swiggy_Data;

--total revenue(INR millions)
SELECT SUM(Price_INR) as total_revenue from Fact_Swiggy_Data;

--avg dish price
SELECT AVG(Price_INR) as avg_dish_price from Fact_Swiggy_Data;

--avg rating
SELECT AVG(Rating) as avg_rating from Fact_Swiggy_Data;


--deep-dive business Analysis

--Monthly Order Trends 
select 
d.year ,
d.month,
d.month_name,
count(*) as total_order
from fact_swiggy_data f 
join dim_date d on f.date_id = d.date_id
group by d.year,
d.month,
d.month_name
order by count(*) desc ; 


USE [swiggy database];
select 
d.year ,
d.month,
d.month_name,
sum(price_INR) as total_revenue
from fact_swiggy_data f 
join dim_date d on f.date_id = d.date_id
group by d.year,
d.month,
d.month_name
order by count(*) desc ; 

--quaterly trend 

select 
d.year ,
d.quarter,
count(*) as total_order
from fact_swiggy_data f 
join dim_date d on f.date_id = d.date_id
group by d.year,
d.quarter
order by count(*) desc;

--yearly trend 
select 
d.year ,
count(*) as total_order
from fact_swiggy_data f 
join dim_date d on f.date_id = d.date_id
group by d.year
order by count(*) desc;

--oreder by day of week [ mon-sun]
 select 
   DATENAME(WEEKDAY, d.full_date) AS day_name,
   COUNT(*) as total_order
FROM fact_swiggy_data f 
join dim_date d on f.date_id = d.date_id
group by DATENAME(weekday, d.full_date), DATEPART(weekday, d.full_date)
order by DATEPART (weekday, d.full_date);

--top 10 city by order volume

USE [swiggy database];
SELECT top 10
    l.city,
    sum(f.price_INR) AS total_revenue FROM Fact_Swiggy_Data f
JOIN Dim_Location l
    ON l.location_id = f.location_id
GROUP BY l.city
order by count(*) desc;


--revenue contribution by state
SELECT top 10
    l.state,
    sum(f.price_INR) AS total_revenue FROM Fact_Swiggy_Data f
JOIN Dim_Location l
    ON l.location_id = f.location_id
GROUP BY l.state
order by count(*) desc;

--top 10 restaurant by order
SELECT TOP 10
    r.restaurant_name,
    SUM(f.price_INR) AS total_revenue
FROM Fact_Swiggy_Data f
JOIN Dim_Restaurant r
    ON r.restaurant_id = f.restaurant_id
GROUP BY r.restaurant_name
ORDER BY COUNT(*) DESC;


















































