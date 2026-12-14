create database  ecommerce_sla_db;
use ecommerce_sla_db;

drop table if exists raw_orders;

create table raw_orders (
     order_id varchar(50),
     order_date varchar(50),
     ship_date varchar(50),
     delivery_date varchar(50),
     customer_id varchar(50),
     region varchar(50),
     warehouse_id varchar(50),
     category varchar(50),
     shipping_mode varchar(50),
     sla_target_days varchar(50),
     order_status varchar(50),
     payment_method varchar(50),
     quantity varchar(50),
     order_amount varchar(50),
     shipping_cost varchar(50),
     promised_delivery_days varchar(50)
);

select count(*) from raw_orders;

create table cleaned_orders as 
select *
from (
   select *,
       row_number() over (
          partition by trim(order_id)
          order by 
              (case when trim(delivery_date) <> '' then 1 else 0 end ) desc,
              (case when trim(ship_date) <> '' then 1 else 0 end ) desc
	   ) as rn
   from raw_orders
   where trim(order_id) <> ''
) as ranked_orders
where rn = 1;






