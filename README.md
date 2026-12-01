# Retail Sales Analysis: Excel, SQL, Power BI and Python
An end-to-end analysis of 541,909 online retail transactions from a UK gift
retailer (Dec 2010 to Dec 2011), built in four tools. Every key number was
reconciled across all four to make sure the results agree.
## Business questions
1. Which products, countries and customers drive revenue?
2. How does revenue change month to month?
3. How large is the returns problem?
4. How loyal are customers, and which groups matter most?
## Key findings
- Net revenue was 9.73M pounds from 19,772 orders and 4,362 identified
customers.
- September to November produce 41% of January to November 2011 revenue, so
stock and campaigns should start in August.
- The top 20% of customers give 74% of revenue. About 65% of customers who
ordered bought more than once.
- The UK is 84.7% of revenue. The Netherlands, EIRE and Germany are the
largest export markets, but almost all Netherlands revenue comes from one
customer.
- The reported return rate (4.7%) is inflated by two cancelled bulk orders.
The adjusted rate is 2.3%.
- Only about 20% of customers buy again the month after their first purchase,
then retention stays flat at 22 to 27%.
- RFM segmentation: the top segment (about 35% of customers) generates about
74% of revenue.
## Dashboards
### Excel
![Excel dashboard](images/excel_dashboard.png)
### Power BI
![Power BI overview](images/powerbi_overview.png)
![Power BI customers](images/powerbi_customer.png)
## Data cleaning
541,909 rows were reduced to 531,235:

| Step | Rows removed | Rows left |
|---|---|---|
| Raw data | | 541,909 |
| Exact duplicates | 5,268 | 536,641 |
| Postage, fee and manual rows | 2,910 | 533,731 |
| Zero-price rows | 2,495 | 531,236 |
| One pricing error (invoice 556444, 38,970 pounds) | 1 | 531,235 |

![SQL row counts](images/sql_row_counts.png)
## What I did in each tool
| Tool | What I did | Files |
|---|---|---|
| Excel | Cleaning, pivot tables, formulas, dashboard with slicers, business insights | [excel/](excel/) |
| SQL (SQLite) | Cleaning with CTEs, window functions, joins; KPIs; cohort retention | [sql/retail_analysis.sql](sql/retail_analysis.sql) |
| Power BI | Data model with calendar and product tables, 19 DAX measures, two-page dashboard | [powerbi/](powerbi/) |
| Python (pandas) | Cleaning, KPIs, charts, cohort retention heatmap, RFM segmentation | [python/retail_sales_analysis.ipynb](python/retail_sales_analysis.ipynb) |
### Python charts
![Monthly revenue](images/python_monthly_revenue.png)
![Retention heatmap](images/python_retention_heatmap.png)
## Limitations
- The data covers 13 months, so there is no year-on-year comparison. December
2011 is a partial month (the data ends on 9 December).
- About 15.5% of revenue has no customer ID, so customer analysis covers
about 84.5% of revenue.
- Customer segments in the RFM analysis use my own cut-offs; different cutoffs would give different numbers.
## Full files
- [Excel workbook (Google Drive)](https://docs.google.com/spreadsheets/d/1KmTAup9bqzpXoWUS5pKhJo9fw_BcYA-5/edit?usp=sharing&ouid=114050067734676567404&rtpof=true&sd=true)
## How to reproduce
1. Download the Online Retail dataset (UCI Machine Learning Repository) and
save it as CSV.
2. SQL: import it into SQLite as the table raw_sales, then run
sql/retail_analysis.sql.
3. Python: open python/retail_sales_analysis.ipynb in Google Colab, upload
the CSV, and run all cells.
## Data source
Online Retail dataset, UCI Machine Learning Repository.
## About me
Diksha Pareek, B.E. Computer Engineering (2026). [LinkedIn](https://www.linkedin.com/in/dikshapareek/)
| Postage, fee and manual rows | 2,910 | 533,731 |
| Zero-price rows | 2,495 | 531,236 |
| One pricing error (invoice 556444, 38,970 pounds) | 1 | 531,235 |
