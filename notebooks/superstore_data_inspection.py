import pandas as pd
import numpy as np
import matplotlib.pyplot as plt

# dataset loding & inspection
df = pd.read_excel('data_inspection/sample_-_superstore.xls')

# informationof rows and columns by default return 5 rows
print(df.head())

# return number of rows and columns in this format (rows, columns)
print(df.shape)

# return all columns names available in data
print(df.columns)

# return columns information like data type, null values, data type, etc
print(df.info())

# missing values in data columns
print(df.isnull().sum())

# total number of missing values in data
print(df.isnull().sum().sum())

# duplicates records in data
print(df.duplicated().sum())

# Date range 
print("Start Date: ", df['Order Date'].min())
print("End Date: ", df['Order Date'].max())

# # unique business categories
print("Categories: ", df['Category'].unique())
print("Sub-Categories: ", df['Sub-Category'].unique())
print("Regions: ", df['Region'].unique())
print("Segments: ", df['Segment'].unique())

# # Numerical summary
print(df[['Sales', 'Quantity', 'Discount', 'Profit']].describe())

# year wise order count 
print(df['Order Date'].dt.year.value_counts().sort_index())

# python data cleaning
# check invalid shipping dates 
invalid_dates = df[df["Ship Date"] < df["Order Date"]]

print("Invalid Date Records: ", len(invalid_dates))
print(invalid_dates[["Order Date", "Ship Date"]].head())

# Future-dated orders
today = pd.Timestamp('2026-12-09')
future_orders = df[df["Order Date"] > today]
print("Future dated recods: ", len(future_orders))

# sales validation
print("Invalid Sales: ", (df["Sales"] <= 0).sum())

# Quantity validation 
print("Invalid Quantity: ", (df["Quantity"] <= 0).sum())

# Discount validation
print("Invalid Discount: ", ((df["Discount"] < 0) | (df["Discount"] > 1)).sum())

# negative profit check
print("Loss-making reords: ", (df["Profit"] < 0).sum())

# categorial consistency
print("Categories: ", df["Category"].unique())
print("Regions: ", df["Region"].unique())
print("Segments: ", df["Segment"].unique())
print("Ship Mode: ", df["Ship Mode"].unique())

# trailing spaces check
text_columns = df.select_dtypes(include="object").columns
for col in text_columns:
    spaces = df[col].ne(df[col].str.strip()).sum()
    print(col, ":", spaces) # here the postal code still showing 9983 records even if we cleaned it below because the cleaned postal code are stored in df_clean which is copy of postal code not original

# int postal code before cleaning
postal_issues = df[
    df["Postal Code"].ne(df["Postal Code"].str.strip())
]

print(postal_issues["Postal Code"].head(10).tolist())
print(df["Postal Code"].value_counts(dropna=False).head(10))

# checking postal code data types
print(df["Postal Code"].map(type).value_counts())
print(df["Postal Code"].head(10).apply(
    lambda x: (repr(x), type(x).__name__)
))

# checking whitespace issues
postal = df["Postal Code"]
string_mask = postal.map(lambda x: isinstance(x, str))
postal_strings = postal[string_mask]
print("Actual whitespace issues: ",
      postal_strings.ne(postal_strings.str.strip()).sum()
)
print(df.loc[string_mask, "Postal Code"].unique()[:20])

# cleaned postal code
df_clean = df.copy()
df_clean["Postal Code"] = df_clean["Postal Code"].astype("string")
print(df_clean["Postal Code"].dtype)
print(df_clean["Postal Code"].head(10))

# numpy operations
# numpy array creation
sales_array = np.array(df_clean["Sales"])
print(sales_array)
print(type(sales_array))
print(sales_array.shape)

# numerical operations on numpy array
print("Total Sales: ", np.sum(sales_array))
print("Average Sales: ", np.mean(sales_array))
print("Minimum Sales: ", np.min(sales_array))
print("Maximum Sales: ", np.max(sales_array))
print("Median Sales: ", np.median(sales_array))

# profit and quantity numerical operations
profit_array = np.array(df_clean["Profit"])
quantity_array = np.array(df_clean["Quantity"])

print("Total Profit: ", np.sum(profit_array))
print("Average Profit: ", np.mean(profit_array))
print("Median Profit: ", np.median(profit_array))

print("Total Quantity: ", np.sum(quantity_array))
print("Average Quantity: ", np.mean(quantity_array))

# conditional filtering on numpy array
# high - value sales: sales greater than 1000
high_sales = sales_array[sales_array > 1000]
print("High-value orders: ", len(high_sales))
print(high_sales[:10])

# loss - making orders: profit less than zero
loss_orders = profit_array[profit_array < 0]
print("Loss-making orders: ", len(loss_orders))

# high - discount orders: discount greater than or equal to 0.5
discount_array = np.array(df_clean["Discount"])
high_discount = discount_array[discount_array >= 0.5]
print("High-discount records: ", len(high_discount))

# EDA - Exploratory Data Analysis
# Product Performance Analysis
product_sales = df_clean.groupby("Product Name")["Sales"].sum().sort_values(ascending=False)
print(product_sales.head(10))

product_profit = df_clean.groupby("Product Name")["Profit"].sum().sort_values(ascending=False)
print(product_profit.head(10))

# Category Performance Analysis
category_performance = df_clean.groupby("Category").agg({
    "Sales": "sum",
    "Profit": "sum"
}).sort_values(by="Sales", ascending=False)
print(category_performance)

# Region Performance Analysis
region_performance = df_clean.groupby("Region").agg({
    "Sales": "sum",
    "Profit": "sum"
}).sort_values(by="Sales", ascending=False)
print(region_performance)

# sales & profit distribution
print(df_clean["Sales"].describe())
print(df_clean["Profit"].describe())

# discount vs profitability analysis
discount_analysis = df_clean.groupby("Discount").agg({
    "Sales": "sum",
    "Profit": "sum",
    "Order ID": "count"
}).sort_values("Discount")
print(discount_analysis)

# profit margin analysis
discount_analysis["Profit Margin (%)"] = (
    discount_analysis["Profit"] /
    discount_analysis["Sales"]
) * 100

print(discount_analysis[
    ["Profit", "Profit Margin (%)"]
])

# Data visualization
# Mothly sales trend analysis
monthly_sales = df_clean.groupby(
    df_clean["Order Date"].dt.to_period("M")
)["Sales"].sum()

monthly_sales.index = monthly_sales.index.astype(str)
print(monthly_sales.head(10))

# monthly profit trend visualization - line chart
plt.figure(figsize=(14, 6))

plt.plot(
    monthly_sales.index,
    monthly_sales.values,
    marker="o"
)

plt.title("Monthly Sales Trend")
plt.xlabel("Month")
plt.ylabel("Total Sales")
plt.xticks(rotation=90)
plt.grid(True)
plt.tight_layout()

plt.show()

# Sales vs Profit Scatter Plot
plt.figure(figsize=(10, 6))
plt.scatter(
    df_clean["Sales"],
    df_clean["Profit"],
    alpha=0.5
)

plt.title("Sales vs Profit")
plt.xlabel("Sales")
plt.ylabel("Profit")
plt.grid(True)
plt.tight_layout()

plt.show()