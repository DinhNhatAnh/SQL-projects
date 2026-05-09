/* --------------------
   Case Study Questions
   --------------------*/

-- 1. What is the total amount each customer spent at the restaurant?
SELECT s.customer_id,
SUM(m.price) AS spend
FROM sales s
INNER JOIN menu m
ON s.product_id = m.product_id
GROUP BY s.customer_id;

-- 2. How many days has each customer visited the restaurant?
SELECT customer_id,
COUNT(DISTINCT order_date) AS days
FROM sales
GROUP BY customer_id;

-- 3. What was the first item from the menu purchased by each customer?
WITH cte AS (
	SELECT s.customer_id,
		s.order_date,
		m.product_name,
		RANK() OVER(PARTITION BY customer_id ORDER BY s.order_date ASC) AS rnk,
		ROW_NUMBER() OVER(PARTITION BY customer_id ORDER BY s.order_date ASC) AS row_num
	FROM sales s
	INNER JOIN menu m
	ON s.product_id = m.product_id
) SELECT customer_id,
	product_name
FROM cte
WHERE rnk = 1;

-- 4. What is the most purchased item on the menu and how many times was it purchased by all customers?
SELECT TOP 1 m.product_name,
	COUNT(order_date) AS orders
FROM menu m
INNER JOIN sales s
ON m.product_id = s.product_id
GROUP BY m.product_name
ORDER BY COUNT(order_date) DESC;

-- 5. Which item was the most popular for each customer?
WITH cte AS (
	SELECT m.product_name,
		s.customer_id,
		COUNT(order_date) AS orders,
		RANK() OVER(PARTITION BY customer_id ORDER BY COUNT(order_date) DESC) AS rnk
	FROM menu m
	INNER JOIN sales s
	ON m.product_id = s.product_id
	GROUP BY m.product_name, s.customer_id
)
SELECT customer_id,
	product_name
FROM cte
WHERE rnk = 1;

-- 6. Which item was purchased first by the customer after they became a member?
WITH cte AS (
SELECT s.customer_id,
	order_date,
	s.product_id,
	m.product_name,
	me.join_date,
	RANK() OVER(PARTITION BY s.customer_id ORDER BY order_date) AS rnk
FROM sales s
INNER JOIN members me ON s.customer_id = me.customer_id
INNER JOIN menu m ON s.product_id = m.product_id
WHERE order_date >= join_date
)
SELECT customer_id,
	product_name
FROM cte 
WHERE rnk = 1

-- 7. Which item was purchased just before the customer became a member?
SELECT s.customer_id,
	order_date,
	s.product_id,
	m.product_name,
	me.join_date
FROM sales s
INNER JOIN members me ON s.customer_id = me.customer_id
INNER JOIN menu m ON s.product_id = m.product_id
WHERE order_date < join_date;

-- 8. What is the total items and amount spent for each member before they became a member?
SELECT s.customer_id,
	COUNT(order_date) AS orders,
	SUM(price) AS amount
FROM sales s
INNER JOIN members me ON s.customer_id = me.customer_id
INNER JOIN menu m ON s.product_id = m.product_id
WHERE order_date < join_date
GROUP BY s.customer_id;

-- 9.  If each $1 spent equates to 10 points and sushi has a 2x points multiplier - how many points would each customer have?
SELECT s.customer_id,
	SUM(CASE
			WHEN m.product_name = 'sushi' THEN price * 20
		ELSE price * 10
		END) AS points
FROM menu m
INNER JOIN sales s ON m.product_id = s.product_id
GROUP BY s.customer_id

-- 10. In the first week after a customer joins the program (including their join date) they earn 2x points on all items, 
-- not just sushi - how many points do customer A and B have at the end of January?

SELECT s.customer_id,
	SUM(CASE
			WHEN s.order_date between me.join_date and DATEADD(day, 6, me.join_date) THEN m.price * 20
			WHEN m.product_name = 'sushi' THEN m.price * 20
		ELSE m.price * 10
		END) AS points
FROM menu m
INNER JOIN sales s ON m.product_id = s.product_id
INNER JOIN members me ON me.customer_id = s.customer_id
WHERE DATETRUNC(month, s.order_date) = '2021-01-01'
GROUP BY s.customer_id;

--Bonus Questions
--Join All The Things
SELECT s.customer_id,
	s.order_date,
	m.product_name,
	m.price,
	CASE
		WHEN s.order_date < join_date THEN 'N'
		WHEN s.order_date >= join_date THEN 'Y'
	ELSE 'N'
	END AS member
FROM sales s
INNER JOIN menu m ON s.product_id = m.product_id
LEFT JOIN members me ON s.customer_id = me.customer_id;

--Rank All The Things
WITH cte AS (
	SELECT s.customer_id,
		s.order_date,
		m.product_name,
		m.price,
		CASE
			WHEN me.join_date IS NULL THEN 'N'
			WHEN s.order_date < me.join_date THEN 'N'
		ELSE 'Y'
		END AS member
	FROM sales s
	INNER JOIN menu m ON s.product_id = m.product_id
	LEFT JOIN members me ON s.customer_id = me.customer_id
	ORDER BY s.customer_id,
		s.order_date,
		m.price DESC
)
SELECT *,
	CASE
		WHEN member = 'N' THEN null
	ELSE
		RANK() OVER(PARTITION BY customer_id, member ORDER BY order_date)
	END AS ranking
FROM cte;