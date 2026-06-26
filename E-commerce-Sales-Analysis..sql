show databases;
use `e-commerce-sales-analytics`;
show tables

-- View the table name

SELECT *
From `ecommerce order`;

SELECT distinct (Product_Category)
From `ecommerce order`
Limit 0, 1000;

-- No of Records is there!

SELECT COUNT(*) AS Total_Orders
FROM `ecommerce order`;

-- Top 3 Product in Each Category

WITH ProductSales AS 
 (
  SELECT 
	Product_ID,
    Product_Category,
    Order_ID,
    SUM(Order_Amount) AS Total_Sales,
    DENSE_RANK()
		OVER(PARTITION BY Product_Category Order By SUM(Order_Amount)DESC) AS Ranking
        FROM `ecommerce order`
        Group BY Product_Category, Order_ID, Product_ID
  ) 
  SELECT * 
  FROM ProductSales
  WHERE Ranking <= 3;
  
  -- Customer Lifetime Value Ranking
  
  WITH CustomerRevenue AS
	(
		Select Customer_ID,
        SUM(Order_Amount) Revenue,
        SUM(Profit_Amount) Profit
	From `ecommerce order`
    Group By Customer_ID
    )
    select *,
    NTILE(5)OVER(ORDER BY Revenue DESC) AS Customer_Tier
    From CustomerRevenue ;
    
-- Detect Revenue Drop Month-Over-Month

WITH MonthlyRevenue AS
	(
		select
			Year,
            Month,
            SUM(Order_Amount) AS Revenue
	From `ecommerce order`
    Group By  Year, Month
	)
    select *,
LAG(Revenue)Over(Order By Year,Month) P_Rev, 
Revenue -
LAG(Revenue)Over(Order By Year,Month) Rev_Diff
From MonthlyRevenue;
    
-- Running Profit by Country

SELECT
Country,
Order_Date,
SUM(Profit_Amount)
OVER(
PARTITION BY Country
ORDER BY Order_Date
) RunningProfit
FROM `ecommerce order`;

-- Highest Order Per Customer

SELECT *
FROM `ecommerce order` as e
WHERE Order_Amount =(
SELECT MAX(Order_Amount)
FROM `ecommerce order`
WHERE Customer_ID = e.Customer_ID
);
    
-- Consecutive Purchase Detection

SELECT
Customer_ID,
Order_Date,
DATEDIFF
	(
		Order_Date,
		LAG(Order_Date)
		OVER(PARTITION BY Customer_ID ORDER BY Order_Date)
	) DaysGap
FROM `ecommerce order`;

-- Customers Above Country Average

SELECT
Customer_ID,
Country,
SUM(Order_Amount) Revenue
FROM `ecommerce order` e
GROUP BY Customer_ID,Country
HAVING Revenue>
	(
		SELECT AVG(CustomerRevenue)
	FROM
		(
		SELECT SUM(Order_Amount) CustomerRevenue
		FROM `ecommerce order`
		WHERE Country=e.Country
		GROUP BY Customer_ID
		)x
);

-- Pareto Analysis (80/20 Rule)

WITH Revenue AS
	(
	  SELECT
	  Product_ID,
	  SUM(Order_Amount) Sales
FROM `ecommerce order`
GROUP BY Product_ID
	),

Running AS
	(
		SELECT *,
		SUM(Sales)
	OVER(
		ORDER BY Sales DESC
		) RunningSales,
	SUM(Sales)
	OVER() TotalSales 
	FROM Revenue
	)

SELECT *,
RunningSales/TotalSales*100 Percentage
FROM Running;

-- Revenue Contribution %

SELECT
	Product_Category,
    SUM(Order_Amount) AS Revenue,
Round 
	(
		SUM(Order_Amount)*100/
        SUM(SUM(Order_Amount))OVER(), 2
        ) Percentage
From `ecommerce order`
Group By Product_Category;

-- Repeat Purchase Analysis

SELECT 
	Customer_ID ,
    count(*) Orders,
case
	WHEN COUNT(*)>=10 THEN 'Platinum'
	WHEN COUNT(*)>=5 THEN 'Gold'
	WHEN COUNT(*)>=2 THEN 'Silver'
ELSE 'Bronze'
END CustomerSegment
From `ecommerce order`
Group By Customer_ID
Order by Orders ASC;

-- Cohort Analysis

WITH FirstPurchase AS
(
SELECT
	Customer_ID,
	MIN(Order_Date) FirstOrder
FROM `ecommerce order`
GROUP BY Customer_ID
)

SELECT
	YEAR(f.FirstOrder) CohortYear,
	MONTH(f.FirstOrder) CohortMonth,
	COUNT(DISTINCT e.Customer_ID) Customers
FROM `ecommerce order` e
JOIN FirstPurchase f
ON e.Customer_ID=f.Customer_ID
GROUP BY CohortYear,CohortMonth;

Monthly Growth %

WITH Revenue AS
(
	SELECT
	Year,
	Month,
	SUM(Order_Amount) Sales
FROM `ecommerce order`
GROUP BY Year,Month
)

SELECT *,
	ROUND
    (
		(Sales-
		LAG(Sales)
		OVER(ORDER BY Year,Month))
		/
		LAG(Sales)
	OVER(ORDER BY Year,Month)
	*100,2
) 
	GrowthPercent
	FROM Revenue;
	
-- 7-Day Rolling Revenue
    
    SELECT
Order_Date,
SUM(Order_Amount)
OVER(
ORDER BY Order_Date
ROWS BETWEEN 6 PRECEDING
AND CURRENT ROW
)
RollingRevenue
FROM `ecommerce order`;

-- Monthly Customer Retention

WITH MonthlyOrders AS 
	(
		SELECT
		Customer_ID,
		YEAR(Order_Date) AS Yr,
		MONTH(Order_Date) AS Mn
FROM `ecommerce order`
GROUP BY Customer_ID,Yr,Mn
)

SELECT
a.Yr,
a.Mn,
COUNT(DISTINCT a.Customer_ID) RetainedCustomers
FROM MonthlyOrders a
JOIN MonthlyOrders b
ON a.Customer_ID=b.Customer_ID
AND PERIOD_DIFF(a.Yr*100+a.Mn,b.Yr*100+b.Mn)=1
GROUP BY a.Yr,a.Mn;







