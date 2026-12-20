\# RetailIQ — Retail Sales \& Business Intelligence



An end-to-end data analytics project analysing UK online retail transactions to identify sales trends, customer behaviour, product performance and cancellation patterns.



\## Key Performance Indicators



| Metric | Result |

|---|---:|

| Original transaction records | 541,909 |

| Cleaned transaction records | 536,641 |

| Gross sales | £10.64 million |

| Net revenue | £9.75 million |

| Sales orders | 19,960 |

| Identified customers | 4,372 |

| Purchasing customers | 4,338 |

| Repeat customers | 2,845 |

| Repeat purchase rate | 65.58% |

| Cancellation value | £893,979.73 |

| Cancellation value rate | 8.40% |



\## Tools and Technologies



\- Python — Data exploration and cleaning

\- SQL and SQLite — Database management and advanced analytics

\- Power Query — Data transformation

\- Power BI — Interactive visualisation

\- DAX — Business KPI calculations

\- Git and GitHub — Version control



\## Power BI Dashboard



\### Executive Overview



!\[Executive Overview](screenshots/01\_executive\_overview.png)



\### Product Performance



!\[Product Performance](screenshots/02\_product\_performance.png)



\### Customer Analytics



!\[Customer Analytics](screenshots/03\_customer\_analytics.png)



\### Returns \& Cancellations



!\[Returns and Cancellations](screenshots/04\_returns\_cancellations.png)



\## Key Business Insights



\- Repeat purchases account for 65.58% of purchasing customers.

\- The United Kingdom is the largest revenue-generating market.

\- November 2011 was the strongest month for net revenue.

\- RFM analysis identified 454 Champions, representing 10.38% of identified customers and contributing 54.11% of their reported net spending.

\- High sales volume does not always translate into high net revenue because of cancellations.



\## Project Structure



\- dashboard/ — Power BI report

\- docs/ — Data quality reports, KPI definitions and business insights

\- scripts/ — Reproducible Python scripts

\- sql/ — Database schema and analytical queries

\- screenshots/ — Dashboard previews



\## Dataset



UCI Online Retail Dataset (2010–2011).



Source: https://archive.ics.uci.edu/dataset/352/online-retail



Raw datasets and the local SQLite database are excluded from version control.



\## Limitations



\- December 2011 contains incomplete monthly data.

\- The RFM analysis is a full-period snapshot.

\- Cancellation values include some non-merchandise adjustments and should not be interpreted as confirmed physical returns.

\- Product costs and profit margins are unavailable.



\## Author



Shreeya Dhakal



LinkedIn: https://www.linkedin.com/in/shreeya-dhakal-5303b4195/

