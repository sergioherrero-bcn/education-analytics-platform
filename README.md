# Education Analytics Platform

![R](https://img.shields.io/badge/R-276DC3?style=flat&logo=r&logoColor=white)
![Shiny](https://img.shields.io/badge/Shiny-276DC3?style=flat&logo=r&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=flat&logo=python&logoColor=white)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?style=flat&logo=postgresql&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=flat&logo=docker&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)

> Full-stack analytics platform for secondary education centers. Interactive dashboards for academic performance, attendance tracking, and competency assessment â€” powered by a Python ETL pipeline and R/Shiny frontend.

🔗 — **[Live Demo](https://gdhrur-sergio-herrero.shinyapps.io/tfg_bi_educatiu/)** · Demo credentials: `avalua_tfg` / `uoc_tfg`

![Login Page](docs/screenshots/0_Login.png)
![Dashboard Overview](docs/screenshots/1_VisioGeneral.png)
![Academic Performance](docs/screenshots/2_RendimentAcademic.png)
![Attendance and Absenteeism](docs/screenshots/3_AssistAbsent.png)
![Competency Tests](docs/screenshots/4_ProvesCompetencies.png)

## Overview

This platform provides education professionals with a data-driven tool to monitor and analyze student outcomes across multiple dimensions: academic grades, attendance patterns, and standardized competency test results.

Built as a complete data application â€” from database design and ETL pipeline through to interactive dashboards â€” it demonstrates end-to-end ownership of the full data stack.

### Key Features

- **Dashboard with KPIs**: global averages, failure rates, absenteeism, competency scores
- **Academic Performance module**: grade distributions by subject, group, and trimester with interactive drill-down
- **Attendance & Absenteeism module**: absence tracking, trend analysis, pattern detection
- **Competency Assessment module**: standardized test results with correlation analysis and demographic breakdowns
- **Authentication system**: login/logout with session management
- **Dual data source**: runs on PostgreSQL or Parquet files (configurable via environment variable)

## Data Model

![DB Diagram](docs/screenshots/Esquema_BD.png)

All tables include proper constraints: foreign keys with cascade rules, unique constraints for business rules (e.g., one grade per student/subject/trimester), and check constraints for data validation (grade range 0â€“10, trimester 1â€“3, gender values).

## Tech Stack

| Layer | Technology | Details |
|-------|-----------|---------|
| **Frontend** | R Shiny + bslib + plotly | 4 modular tabs, reactive UI, interactive charts |
| **Backend** | R (dplyr, tidyr, ggplot2, DT) | Data processing, statistical analysis |
| **ETL** | Python + SQLAlchemy + pandas + pyarrow | ORM models, data generation (Faker), Parquet export |
| **Database** | PostgreSQL 17 | Relational model with 9 tables, FK/UK/CK constraints |
| **Infra** | Docker + Docker Compose | Containerized PostgreSQL, reproducible setup |
| **Testing** | pytest (Python) + testthat (R) | Unit tests for ETL pipeline and Shiny modules |

## Quick Start

### Option A: Run with Parquet files (no database needed)

```bash
git clone https://github.com/sergioherrero-bcn/education-analytics-platform.git
cd education-analytics-platform

# Install R dependencies
Rscript -e "renv::restore()"

# Run the app (uses bundled Parquet files by default)
Rscript -e "shiny::runApp('shiny_app', port = 3838)"
```

Open [http://localhost:3838](http://localhost:3838) and log in with `avalua_tfg` / `uoc_tfg`.

### Option B: Run with PostgreSQL (full stack)

```bash
# Copy and configure environment variables
cp .env.example .env
# Edit .env with your preferred credentials

# Start PostgreSQL
docker-compose up -d

# Create schema and seed the database
cd etl_pipeline
pip install -r requirements.txt
python src/create_schema.py
python src/seed_db.py

# Run ETL to generate Parquet files
python src/etl_script.py

# Start the Shiny app (set DATA_SOURCE=postgresql in .env)
cd ..
Rscript -e "shiny::runApp('shiny_app', port = 3838)"
```

## Project Structure

```text
education-analytics-platform/
├── shiny_app/                    # R/Shiny application
│   ├── app.R                     # Entry point
│   ├── global.R                  # Data loading and shared objects
│   ├── ui.R                      # UI definition (login + dashboard)
│   ├── server.R                  # Server logic (auth + module orchestration)
│   ├── config.R                  # Data source configuration
│   ├── R/                        # Shiny modules
│   │   ├── app_dependencies.R    # Library loading, auth, data loader
│   │   ├── mod_visio_general.R   # Overview dashboard (KPIs + trends)
│   │   ├── mod_rendiment_academic.R  # Academic performance analysis
│   │   ├── mod_assistencia.R     # Attendance and absenteeism tracking
│   │   └── mod_competencies.R    # Competency test analysis
│   ├── tests/                    # testthat tests
├── etl_pipeline/                 # Python ETL
│   ├── src/
│   │   ├── models.py             # SQLAlchemy ORM (9 tables)
│   │   ├── db_connector.py       # Database connection (singleton)
│   │   ├── create_schema.py      # Schema creation from ORM
│   │   ├── seed_db.py            # Synthetic data generation (Faker)
│   │   └── etl_script.py         # Extract → Transform → Load to Parquet
│   ├── tests/                    # pytest tests
│   └── requirements.txt
├── data/
│   └── processed_data/           # Parquet files (9 tables)
├── docs/
│   ├── screenshots/              # App screenshots
├── docker-compose.yml
├── Dockerfile
├── .env.example
├── renv.lock                     # R dependency lock file
├── LICENSE                       # MIT
└── README.md
```

## Dashboard Modules

### 1. Overview Dashboard
Global KPIs at a glance: average grades, failure rates, absenteeism, and competency test scores. Trend charts showing monthly evolution of grades by subject and absenteeism by education level.

### 2. Academic Performance
Deep-dive into grade distributions with interactive filters by academic year, course level, subject, group, and trimester. Boxplots, histograms, and comparison tables.

### 3. Attendance & Absenteeism
Track absence patterns across time, subjects, and student groups. Identify at-risk students and seasonal trends.

### 4. Competency Tests
Analyze standardized assessment results with demographic breakdowns (gender, school type, territorial service). Correlation analysis between competency scores and academic performance.

## Design Decisions

- **Dual data source** (PostgreSQL / Parquet): makes the app deployable anywhere â€” from a Docker stack to shinyapps.io without a database
- **Shiny modules**: each tab is an independent module with its own UI/Server, enabling parallel development and testing
- **SQLAlchemy ORM** for the ETL: provides schema validation, relationship management, and a clean Python API over raw SQL
- **Parquet as interchange format**: columnar storage with compression, fast reads from R via Arrow, ideal for analytical workloads
- **Synthetic data with Faker**: realistic test data that respects all constraints, enabling full demo without real student data

## What I Learned

- Designing a complete data application from relational model to interactive dashboard
- Building modular Shiny applications with proper separation of concerns
- Implementing ETL pipelines with SQLAlchemy ORM and data quality constraints
- Managing dual data backends with environment-based configuration
- Deploying R applications with Docker and ShinyProxy
- Writing tests for both data pipelines (pytest) and interactive applications (testthat)

## Author

**Sergio Herrero** — Senior Data Solutions Developer

- [LinkedIn](https://linkedin.com/in/seherrero)
- [GitHub](https://github.com/sergioherrero-bcn)

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.