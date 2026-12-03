Olist E-commerce SQL Analysis - PostgreSQL analysis of the Brazilian E-Commerce Public Dataset by Olist (Kaggle)
order funnel, monthly trend, repeat purchase, cohort retention, delivery vs reviews and customer segments.

Investigating revenue sources and customer churn

Data

7 tables - customers, orders, order_items, order_payments, order_reviews, products and category_translation.
Six were loaded with the DBeaver CSV import. The reviews file was loaded with psql \copy, because the DBeaver import dropped rows with multi-line comments.

Key numbers
99,441 orders
96,478 delivered (97.0%)
93,358 unique customers
average order value 137.04
revenue about 13.2M
Order funnel: 99,441 placed, 99,281 approved, 97,658 shipped and 96,476 delivered

Findings
Growth stalled in 2018. Monthly orders grew from 750 (Jan 2017) to about 6,000-7,000 a month through 2018 and then flattened. November 2017 witnessed a peak at 7,289 orders which was driven by 1,147 orders on 24 Nov 2017 (Black Friday).
The repeat-purchase rate is 3.00% (2,801 of 93,358 customers) and month-1 cohort retention is between 0.18% and 0.72% in every cohort.
Late delivery Reviews - About 8% of reviewed orders arrived after the estimated date. They averaged 2.57 stars vs 4.29 for on-time orders and 54.0% were rated 1-2 stars vs 9.2%.
Among states with 500+ orders: MA 19.7%, CE 15.3%, BA 14.0% and RJ 13.5%. RJ has the highest volume (12,350 orders).
The top 7 categories make about half of revenue. health_beauty is the largest (9.3%) which is followed by watches_gifts and bed_bath_table.
A small group drives most revenue. High-value one-time buyers are 23.2% of customers and 57.8% of revenue. Repeat customers are 3.0% of customers and 5.5% of revenue, but each spends more on average (260 vs 142 overall).

Recommendations
Offering a second-purchase incentive after delivery would encourage customer for a repeat-buy since 97% of customers buy once.
Standardize delivery times in MA, CE and BA initially and RJ to be prioritized because of its volume.
Target high-value customers which are also one-time buyers with follow-up offers.
Protect the top categories and look at higher-ticket items like watches_gifts.

Notes:
Cohort percentages are based on small numbers for later months so better to read them as a trend and not exact values.
The late-delivery link to reviews is an association but cannot be stated as proof of cause.
Files

olist_project.sql has the table setup, indexes and all queries, in the order they were run.
