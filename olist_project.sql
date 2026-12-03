create table customers (
customer_id text primary key,
customer_unique_id text,
customer_zip_code_prefix text,
customer_city text,
customer_state text
);

create table orders (
order_id text primary key,
customer_id text,
order_status text,
order_purchase_timestamp timestamp,
order_approved_at timestamp,
order_delivered_carrier_date timestamp,
order_delivered_customer_date timestamp,
order_estimated_delivery_date timestamp
);

create table order_items (
order_id text,
order_item_id int,
product_id text,
seller_id text,
shipping_limit_date timestamp,
price numeric(10,2),
freight_value numeric(10,2)
);

create table order_payments (
order_id text,
payment_sequential int,
payment_type text,
payment_installments int,
payment_value numeric(10,2)
);

create table order_reviews (
review_id text,
order_id text,
review_score int,
review_comment_title text,
review_comment_message text,
review_creation_date timestamp,
review_answer_timestamp timestamp
);

create table products (
product_id text primary key,
product_category_name text,
product_name_lenght int,
product_description_lenght int,
product_photos_qty int,
product_weight_g int,
product_length_cm int,
product_height_cm int,
product_width_cm int
);

create table category_translation (
product_category_name text,
product_category_name_english text
);

create index idx_orders_customer on orders(customer_id);
create index idx_items_order on order_items(order_id);
create index idx_items_product on order_items(product_id);
create index idx_reviews_order on order_reviews(order_id);
create index idx_customers_unique on customers(customer_unique_id);
analyze;

select 'customers' as tbl, count(*) as rows from customers
union all select 'orders', count(*) from orders
union all select 'order_items', count(*) from order_items
union all select 'order_payments', count(*) from order_payments
union all select 'order_reviews', count(*) from order_reviews
union all select 'products', count(*) from products
union all select 'category_translation', count(*) from category_translation;

select order_status, count(*) as orders,
round(100.0 * count(*) / sum(count(*)) over (), 2) as pct
from orders
group by order_status
order by orders desc;

select min(order_purchase_timestamp) as first_order, max(order_purchase_timestamp) as last_order
from orders;

select count(*) as orders,
count(order_delivered_customer_date) as with_delivery_date,
count(*) - count(order_delivered_customer_date) as missing_delivery_date
from orders;

select count(distinct o.order_id) as delivered_orders,
count(distinct c.customer_unique_id) as unique_customers,
round(sum(oi.price), 0) as revenue,
round(sum(oi.price) / count(distinct o.order_id), 2) as avg_order_value
from orders o
join customers c on o.customer_id = c.customer_id
join order_items oi on o.order_id = oi.order_id
where o.order_status = 'delivered';

with monthly as (
select date_trunc('month', o.order_purchase_timestamp)::date as month,
count(distinct o.order_id) as orders,
sum(oi.price) as revenue
from orders o
join order_items oi on o.order_id = oi.order_id
where o.order_status = 'delivered'
group by 1
)
select month, orders, round(revenue, 0) as revenue,
round(100.0 * (revenue - lag(revenue) over (order by month)) / nullif(lag(revenue) over (order by month), 0), 1) as growth_pct
from monthly
where month between '2017-01-01' and '2018-08-01'
order by month;

select o.order_purchase_timestamp::date as day, count(distinct o.order_id) as orders
from orders o
where o.order_status = 'delivered'
and o.order_purchase_timestamp >= '2017-11-01'
and o.order_purchase_timestamp < '2017-12-01'
group by 1
order by orders desc
limit 5;

select count(*) as placed,
count(order_approved_at) as approved,
count(order_delivered_carrier_date) as shipped,
count(order_delivered_customer_date) as delivered
from orders;

with per_customer as (
select c.customer_unique_id, count(distinct o.order_id) as n_orders
from orders o
join customers c on o.customer_id = c.customer_id
where o.order_status = 'delivered'
group by 1
)
select count(*) as customers,
count(*) filter (where n_orders > 1) as repeat_customers,
round(100.0 * count(*) filter (where n_orders > 1) / count(*), 2) as repeat_rate_pct
from per_customer;

with first_month as (
select c.customer_unique_id,
min(date_trunc('month', o.order_purchase_timestamp))::date as cohort_month
from orders o
join customers c on o.customer_id = c.customer_id
where o.order_status = 'delivered'
group by 1
),
active as (
select distinct c.customer_unique_id,
date_trunc('month', o.order_purchase_timestamp)::date as active_month
from orders o
join customers c on o.customer_id = c.customer_id
where o.order_status = 'delivered'
),
cohort_counts as (
select f.cohort_month,
(extract(year from age(a.active_month, f.cohort_month)) * 12 + extract(month from age(a.active_month, f.cohort_month)))::int as month_number,
count(distinct a.customer_unique_id) as customers
from first_month f
join active a on f.customer_unique_id = a.customer_unique_id
group by 1, 2
)
select cohort_month, month_number, customers,
round(100.0 * customers / first_value(customers) over (partition by cohort_month order by month_number), 2) as retention_pct
from cohort_counts
where month_number <= 12 and cohort_month >= '2017-01-01'
order by cohort_month, month_number;

with d as (
select order_id,
case when order_delivered_customer_date > order_estimated_delivery_date then 'Late' else 'On time' end as status,
extract(epoch from (order_delivered_customer_date - order_purchase_timestamp)) / 86400.0 as days
from orders
where order_status = 'delivered' and order_delivered_customer_date is not null
),
r as (
select order_id, avg(review_score) as score
from order_reviews
group by order_id
)
select d.status, count(*) as orders,
round(avg(d.days)::numeric, 1) as avg_days,
round(avg(r.score)::numeric, 2) as avg_score,
round(100.0 * count(*) filter (where r.score <= 2) / count(*), 1) as low_pct
from d
join r on d.order_id = r.order_id
group by d.status;

select c.customer_state, count(*) as orders,
round(100.0 * count(*) filter (where o.order_delivered_customer_date > o.order_estimated_delivery_date) / count(*), 1) as late_pct
from orders o
join customers c on o.customer_id = c.customer_id
where o.order_status = 'delivered' and o.order_delivered_customer_date is not null
group by c.customer_state
having count(*) >= 500
order by late_pct desc
limit 10;

with cat as (
select coalesce(t.product_category_name_english, p.product_category_name, 'unknown') as category,
sum(oi.price) as revenue,
count(distinct oi.order_id) as orders
from order_items oi
join orders o on oi.order_id = o.order_id
join products p on oi.product_id = p.product_id
left join category_translation t on p.product_category_name = t.product_category_name
where o.order_status = 'delivered'
group by 1
)
select category, round(revenue, 0) as revenue, orders,
round(100.0 * revenue / sum(revenue) over (), 1) as pct_of_revenue,
round(100.0 * sum(revenue) over (order by revenue desc) / sum(revenue) over (), 1) as cumulative_pct
from cat
order by revenue desc
limit 15;

with cust as (
select c.customer_unique_id,
max(o.order_purchase_timestamp) as last_order,
count(distinct o.order_id) as frequency,
sum(oi.price) as monetary
from orders o
join customers c on o.customer_id = c.customer_id
join order_items oi on o.order_id = oi.order_id
where o.order_status = 'delivered'
group by 1
),
ref as (
select max(order_purchase_timestamp) as ref_date from orders
),
scored as (
select cu.customer_unique_id, cu.frequency, cu.monetary,
ntile(4) over (order by (r.ref_date::date - cu.last_order::date) desc) as r_score,
ntile(4) over (order by cu.monetary) as m_score
from cust cu
cross join ref r
),
segmented as (
select *,
case when frequency >= 2 then 'Repeat customers'
when m_score = 4 then 'High-value one-time'
when r_score >= 3 then 'Recent one-time'
else 'Lapsed one-time' end as segment
from scored
)
select segment, count(*) as customers,
round(100.0 * count(*) / sum(count(*)) over (), 1) as pct_of_customers,
round(sum(monetary), 0) as revenue,
round(100.0 * sum(monetary) / sum(sum(monetary)) over (), 1) as pct_of_revenue,
round(avg(monetary), 1) as avg_spend
from segmented
group by segment
order by revenue desc;
