select count(*) from newsql ;

-- define sales funnel and diffrent stages

With funnel_stage as (
	select count(distinct case when event_type='page_view' then user_id end ) as stage_1_view,
	count(distinct case when event_type='add_to_cart' then user_id end ) as stage_2_cart,
	count(distinct case when event_type='checkout_start' then user_id end ) as stage_3_checkout,
	count(distinct case when event_type='payment_info' then user_id end ) as stage_4_payment,
	count(distinct case when event_type='purchase' then user_id end ) as stage_5_purchase
	from newsql
    where event_date >=timestamp(date_sub(current_date(),interval 30 day)
    )
)  


select 
stage_1_view,
round(stage_2_cart*100/stage_1_view) as view_to_cart_rate,

stage_3_checkout,
round(stage_3_checkout*100/stage_2_cart) as cart_to_checkout_rate,

stage_4_payment,
round(stage_4_payment*100/stage_3_checkout) as checkout_to_payment_rate,

stage_5_purchase,
round(stage_5_purchase*100/stage_4_payment) as payment_to_purchase_rate, 
round(stage_5_purchase*100/stage_1_view) as overall_conversion_rate

from funnel_stage;

-- funnel by source
with source_funnel as (
select traffic_source,
	count(distinct case when event_type='page_view' then user_id end ) as Views,
	count(distinct case when event_type='add_to_cart' then user_id end ) as cart,
	count(distinct case when event_type='purchase' then user_id end ) as purchase
    from newsql
    where event_date>=timestamp(date_sub(current_date() ,interval 30 day))
    group by traffic_source
    )
select traffic_source,
Views,
cart,
purchase,
round(cart*100/Views) as cart_conversion_rate,
round(purchase*100/Views) as purchase_conversion_rate,
round(purchase*100/cart) as cart_to_purchase_conversion_rate 
from source_funnel
order by purchase desc
;

-- time to conversion analysis

with user_journey as (
	select 
		user_id,
		min(case when event_type='page_view' then event_date end) as view_time,
		min(case when event_type='add_to_cart' then event_date end) as cart_time,
		min(case when event_type='purchase' then event_date end) as purchase_time
    from newsql
    where event_date>=timestamp(date_sub(current_date(),interval 30 day))
    group by user_id
    having min(case when event_type='purchase' then event_date end) is not null
	
)

select 
	count(*) as converted_users,
    avg(timestampdiff( Minute,cart_time,view_time)) as avg_view_to
from user_journey;

-- revenue from funnel

with total_revenue as (
select count(distinct case when event_type='page_view' then user_id end) as total_visitors,
count(distinct case when event_type='purchase' then user_id end) as total_buyers,
 sum(case when event_type='purchase' then amount end) as total_revenue,
 count(case when event_type='purchase' then 1 end) as total_orders
 from newsql
 where event_date>=timestamp(date_sub(current_date(),interval 30 day)
 ))
    
 select total_visitors,
 total_buyers,
 total_orders,
 total_revenue,
 total_revenue/total_orders as avg_order_value,
 total_revenue/total_buyers as revenue_buyer_value,
 total_revenue/total_visitors as revenue_per_visitors
 from total_revenue;