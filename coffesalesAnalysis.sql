SELECT * FROM sales

-- Q.1 Coffee Consumers Count
-- How many people in each city are estimated to consume coffee, given that 25% of the population does?

SELECT 
	city_name,
	ROUND((population*0.25),2) as total_people_drinks_coffe,
    city_rank
FROM city
ORDER BY 2 DESC

-- -- Q.2
-- Total Revenue from Coffee Sales
-- What is the total revenue generated from coffee sales across all cities in the last quarter of 2023?

SELECT 
	SUM(total) as total_revenue
FROM sales
WHERE EXTRACT(YEAR FROM sale_date) = 2023
AND EXTRACT(QUARTER from sale_date) = 4

--SALE FROM EACH CITY FOR LAST QUARTER 2023

SELECT 
	ci.city_name,
	SUM(total) as total_revenue
FROM city ci
JOIN customers cu
ON ci.city_id = cu.city_id
JOIN sales s
ON cu.customer_id = s.customer_id
WHERE EXTRACT(YEAR FROM sale_date) = 2023
AND EXTRACT(QUARTER from sale_date) = 4
GROUP BY 1
ORDER BY total_revenue DESC

-- Q.3
-- Sales Count for Each Product
-- How many units of each coffee product have been sold?

SELECT 
	p.product_name,
	COUNT(*) as unit_sold
FROM products p
LEFT JOIN sales s
ON p.product_id = s.product_id
GROUP BY p.product_name
ORDER BY 2 DESC

--Q.4 Average Sales Amount per City
--Find each customer’s total sales (per city) and then compute the average total sales per customer–city pair.

SELECT 
	t.customer_name,
	t.city_name,
	AVG(t.total_sales)
FROM 
(SELECT 
	c.customer_name,
	ci.city_name,
	SUM(s.total) as total_sales
FROM sales s
JOIN customers c
ON s.customer_id = c.customer_id
JOIN city ci
ON ci.city_id = c.city_id
GROUP BY c.customer_name,ci.city_name
) as t
-- WHERE t.customer_name = 'Mira Nair'
GROUP BY 1,2
ORDER BY 3 DESC

--Q.4 Average Sales Amount per City
--What is the average sales amount per customer in each city?

SELECT 
	ci.city_name,
	SUM(total) as total_revenue,
	COUNT(DISTINCT cu.customer_id) as user_count,
	ROUND((SUM(total)::NUMERIC/COUNT(DISTINCT cu.customer_id)::numeric),2) as avg_sale_per_city
FROM city ci
JOIN customers cu
ON ci.city_id = cu.city_id
JOIN sales s
ON cu.customer_id = s.customer_id
GROUP BY 1
ORDER BY 2 DESC

--Q.5 City Population and Coffee Consumers  
-- Provide a list of cities along with their populations and estimated coffee consumers.
-- return city_name,total current customers,estimated coffe consumers(25%)

WITH city_table AS (
SELECT 
	city_name,
	ROUND((population*0.25),2) as total_people_drinks_coffe,
    city_rank
FROM city
),
customers AS (
SELECT 
	ci.city_name,
	SUM(total) as total_revenue,
	COUNT(DISTINCT cu.customer_id) as user_count
FROM city ci
JOIN customers cu
ON ci.city_id = cu.city_id
JOIN sales s
ON cu.customer_id = s.customer_id
GROUP BY 1
)

SELECT 
	ci.city_name,
	ci.total_people_drinks_coffe,
	cu.user_count
FROM city_table ci
JOIN customers cu
ON ci.city_name = cu.city_name

--Q.6 Top Selling Products by City**  
-- What are the top 3 selling products in each city based on sales volume?

SELECT * FROM 
(SELECT 
	p.product_name,
	ci.city_name,
	DENSE_RANK() OVER(PARTITION BY ci.city_name ORDER BY SUM(s.total)) AS RANK
FROM sales s
JOIN products p
ON s.product_id = p.product_id
JOIN customers c
ON c.customer_id = s.customer_id
JOIN city ci
ON ci.city_id = c.city_id
GROUP BY p.product_name,ci.city_name ) t
WHERE t.RANK <=3
ORDER BY t.city_name,t.rank desc

--Q.7 Customer Segmentation by City**  
-- How many unique customers are there in each city who have purchased coffee products?

SELECT 
	city_name,
	COUNT(DISTINCT cu.customer_id) as unique_customers
FROM city ci
LEFT JOIN customers cu
ON ci.city_id = cu.city_id
JOIN sales s
ON s.customer_id = cu.customer_id
WHERE 
	s.product_id IN (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14)
GROUP BY 1

--Q.8 Average Sale vs Rent**  
-- Find each city and their average sale per customer and avg rent per customer

WITH average_sale AS (
SELECT 
	ci.city_name,
	SUM(total) as total_revenue,
	COUNT(DISTINCT cu.customer_id) as user_count,
	ROUND((SUM(total)::NUMERIC/COUNT(DISTINCT cu.customer_id)::numeric),2) as avg_sale_per_city
FROM city ci
JOIN customers cu
ON ci.city_id = cu.city_id
JOIN sales s
ON cu.customer_id = s.customer_id
GROUP BY 1
ORDER BY 2 DESC
),
rent_table AS (
SELECT
	city_name,
	estimated_rent
FROM city 
)

SELECT 
	a.city_name,
	a.avg_sale_per_city,
	a.user_count,
	r.estimated_rent,
	ROUND(r.estimated_rent::NUMERIC/a.user_count::NUMERIC,2) AS avg_rent_per_cs
FROM average_sale a
JOIN rent_table r
ON a.city_name = r.city_name
ORDER BY avg_rent_per_cs DESC

--Q.9 Monthly Sales Growth**  
-- Sales growth rate: Calculate the percentage growth (or decline) in sales over different time periods (monthly).
-- by each city

WITH monthly_sales AS (
SELECT 
	c.city_name,
	EXTRACT(YEAR FROM sale_date) as year,
	EXTRACT(MONTH FROM sale_date) as month,
	SUM(s.total) as total_sales
FROM sales s
JOIN customers cu
ON s.customer_id = cu.customer_id
JOIN city c
ON cu.city_id = c.city_id
GROUP BY 1,2,3
ORDER BY 1,2
),
growth_ratio AS (
SELECT 
	city_name,
	year,
	month,
	total_sales,
	LAG(total_sales) OVER(PARTITION BY city_name ORDER BY year,month) as last_month_sale
FROM monthly_sales
)

SELECT 
	city_name,
	year,
	month,
	total_sales,
	last_month_sale,
	ROUND((total_sales - last_month_sale)::numeric/last_month_sale::numeric*100,2) as growth_ratio
FROM growth_ratio 
WHERE last_month_sale IS NOT NULL

--Q.10 Market Potential Analysis**  
-- Identify top 3 city based on highest sales, return city name, total sale, total rent, total customers, estimated  coffee consumer
    
WITH city_table AS (
SELECT 
	ci.city_name,
	SUM(total) as total_revenue,
	COUNT(DISTINCT cu.customer_id) as user_count,
	ROUND((SUM(total)::NUMERIC/COUNT(DISTINCT cu.customer_id)::numeric),2) as avg_sale_per_city
FROM city ci
JOIN customers cu
ON ci.city_id = cu.city_id
JOIN sales s
ON cu.customer_id = s.customer_id
GROUP BY 1
ORDER BY 2 DESC
),
city_rent
AS
(
	SELECT 
		city_name, 
		estimated_rent,
		ROUND((population * 0.25)/1000000, 3) as estimated_coffee_consumer_in_millions
	FROM city
)

SELECT 
	cr.city_name,
	total_revenue,
	cr.estimated_rent as total_rent,
	ct.user_count,
	estimated_coffee_consumer_in_millions,
	ct.avg_sale_per_city,
	ROUND(
		cr.estimated_rent::numeric/
									ct.user_count::numeric
		, 2) as avg_rent_per_city
FROM city_rent as cr
JOIN city_table as ct
ON cr.city_name = ct.city_name
ORDER BY 2 DESC

-- Recomendation
--City 1: Pune
	--1.Average rent per customer is very low,it means customer count also pretty reasonable.
	--2.revenue is high(1258290) among all locations.
	--3.Average sales per customer is also high.

--City 2: Delhi
	--1.Highest estimated coffee consumers at 7.7 million.
	--2.Highest total number of customers, which is 68.
	--3.Average rent per customer is 330 (still under 500).

--City 3: Jaipur
	--1.Highest number of customers, which is 69.
	--2.Average rent per customer is very low at 156.
	--3.Average sales per customer is better at 11.6k.
--NOTE:although chennai has high revenue and avg sale then jaipur,jaipur is being prefered
-- because jaipur has high customers count and low avg rent

