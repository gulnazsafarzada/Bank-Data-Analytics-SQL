-- 1. customer_id = 1001 olan müştərinin son 6 ayda etdikləri əməliyyatların ümumi məbləği haqqın informasiyanı təyin edən sorğunu
--    yazın.
select 
    c.customer_id,
    sum(t.amount) as total_amount
from customers c
join accounts a on c.customer_id = a.customer_id
join transactions t on a.account_id = t.account_id
where c.customer_id = 1001
  and t.transaction_date >= add_months(sysdate, -6)
group by c.customer_id;



-- 2. Hər müştərinin hesablarında olan ümumi balansı və aktiv kredit məbləğini göstərmək:     
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    nvl(a.total_balance, 0) as total_balance,
    nvl(l.total_loan, 0) as total_loan
from customers c
left join (
    select customer_id, sum(balance) as total_balance
    from accounts
    group by customer_id
) a on c.customer_id = a.customer_id
left join (
    select customer_id, sum(loan_amount) as total_loan
    from loans
    where end_date >= sysdate  
    group by customer_id
) l on c.customer_id = l.customer_id;


-- 3. Aktiv depoziti olan müştərilərin depozit və kredit məlumatlarının siyahısını çıxarmaq:  
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    d.deposit_type,
    d.deposit_amount,
    d.start_date as deposit_start,
    d.end_date as deposit_end,
    l.loan_type,
    l.loan_amount,
    l.start_date as loan_start,
    l.end_date as loan_end
from customers c
join deposits d on c.customer_id = d.customer_id
left join loans l on c.customer_id = l.customer_id
where d.end_date >= sysdate;


-- 4. Hər müştərinin son 1 ildə açdığı bütün hesabları və bu hesablara görə edilən əməliyyatların ümumi məbləğini göstərmək:
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    a.account_id,
    a.account_type,
    sum(t.amount) as total_transaction_amount
from customers c
join accounts a on c.customer_id = a.customer_id
left join transactions t on a.account_id = t.account_id
where a.date_opened >= add_months(sysdate, -12)
group by 
    c.customer_id,
    c.first_name,
    c.last_name,
    a.account_id,
    a.account_type;
    
    
-- 5. Hər müştərinin son 1 ildə etdikləri əməliyyatların növlərinə görə ümumi məbləğini göstərmək:    
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    t.transaction_type,
    sum(t.amount) as total_amount
from customers c
join accounts a on c.customer_id = a.customer_id
join transactions t on a.account_id = t.account_id
where t.transaction_date >= add_months(sysdate, -12)
group by 
    c.customer_id,
    c.first_name,
    c.last_name,
    t.transaction_type
order by c.customer_id;


-- 6. Hər müştəri üçün son 6 ayda əməliyyatların ən yüksək məbləğli əməliyyatını təyin edən sorğu yazın:
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    max(t.amount) as max_transaction_amount
from customers c
join accounts a on c.customer_id = a.customer_id
join transactions t on a.account_id = t.account_id
where t.transaction_date >= add_months(sysdate, -6)
group by 
    c.customer_id,
    c.first_name,
    c.last_name;
    
    
-- 7. Hər müştəri üçün son 1 il ərzində hər ay üzrə ümumi balans və depozit məbləğini göstərmək üçün sorğu yazın:   
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    trunc(a.date_opened, 'MM') as month,
    sum(a.balance) as total_balance,
    sum(d.deposit_amount) as total_deposit
from customers c
left join accounts a 
    on c.customer_id = a.customer_id
    and a.date_opened >= add_months(sysdate, -12)
left join deposits d 
    on c.customer_id = d.customer_id
    and d.start_date >= add_months(sysdate, -12)
group by 
    c.customer_id,
    c.first_name,
    c.last_name,
    trunc(a.date_opened, 'MM')
order by c.customer_id, month;



-- 8. Hər müştərinin son 3 ay ərzində hər bir aya görə ən çox əməliyyat edən hesabının məbləğini göstərmək.
with monthly_account_tx as (
    select 
        c.customer_id,
        c.first_name,
        c.last_name,
        a.account_id,
        trunc(t.transaction_date, 'MM') as month,
        sum(t.amount) as total_amount
    from customers c
    join accounts a on c.customer_id = a.customer_id
    join transactions t on a.account_id = t.account_id
    where t.transaction_date >= add_months(sysdate, -3)
    group by 
        c.customer_id,
        c.first_name,
        c.last_name,
        a.account_id,
        trunc(t.transaction_date, 'MM')
),
ranked as (
    select 
        customer_id,
        first_name,
        last_name,
        account_id,
        month,
        total_amount,
        row_number() over (
            partition by customer_id, month 
            order by total_amount desc
        ) rn
    from monthly_account_tx
)
select 
    customer_id,
    first_name,
    last_name,
    account_id,
    month,
    total_amount
from ranked
where rn = 1;


-- 9. Hər müştərinin son 3 ay ərzində müştərilərin ünvanlarına görə hər ay ümumi balansını və ünvanın tipini göstərmək.
select 
    c.customer_id,
    c.first_name,
    c.last_name,
    at.type_name as address_type,
    trunc(a.date_opened, 'MM') as month,
    sum(a.balance) as total_balance
from customers c
join accounts a 
    on c.customer_id = a.customer_id
join address ad 
    on c.customer_id = ad.customer_id
join address_type at 
    on ad.type_id = at.type_id
where a.date_opened >= add_months(sysdate, -3)
group by 
    c.customer_id,
    c.first_name,
    c.last_name,
    at.type_name,
    trunc(a.date_opened, 'MM')
order by c.customer_id, month;


-- 11. Hər müştərinin son 1 il ərzində ən çox əməliyyat edilən günü göstərmək.   
with daily_tx as (
    select 
        c.customer_id,
        c.first_name,
        c.last_name,
        trunc(t.transaction_date) as txn_day,
        count(*) as txn_count,
        sum(t.amount) as total_amount
    from customers c
    join accounts a on c.customer_id = a.customer_id
    join transactions t on a.account_id = t.account_id
    where t.transaction_date >= add_months(sysdate, -12)
    group by 
        c.customer_id,
        c.first_name,
        c.last_name,
        trunc(t.transaction_date)
),
ranked as (
    select 
        customer_id,
        first_name,
        last_name,
        txn_day,
        txn_count,
        total_amount,
        row_number() over (
            partition by customer_id 
            order by txn_count desc, total_amount desc
        ) rn
    from daily_tx
)
select 
    customer_id,
    first_name,
    last_name,
    txn_day,
    txn_count,
    total_amount
from ranked
where rn = 1;   


-- 12. Son 6 ayda ən yüksək kredit məbləğinə sahib olan müştəri haqqında məlumatlar və kredit məbləğini göstərmək.
with loan_rank as (
    select 
        c.customer_id,
        c.first_name,
        c.last_name,
        l.loan_id,
        l.loan_type,
        l.loan_amount,
        l.start_date,
        l.end_date,
        row_number() over (
            order by l.loan_amount desc
        ) as rn
    from customers c
    join loans l on c.customer_id = l.customer_id
    where l.start_date >= add_months(sysdate, -6)
)
select 
    customer_id,
    first_name,
    last_name,
    loan_id,
    loan_type,
    loan_amount,
    start_date,
    end_date
from loan_rank
where rn = 1;


-- 13. Son 1 il ərzində hər müştəri üçün ən çox balans artımı olan ayı göstərmək.
with monthly_balance as (
    select 
        c.customer_id,
        c.first_name,
        c.last_name,
        trunc(a.date_opened, 'MM') as month,
        sum(a.balance) as total_balance
    from customers c
    join accounts a on c.customer_id = a.customer_id
    where a.date_opened >= add_months(sysdate, -12)
    group by 
        c.customer_id,
        c.first_name,
        c.last_name,
        trunc(a.date_opened, 'MM')
),
growth_calc as (
    select 
        customer_id,
        first_name,
        last_name,
        month,
        total_balance,
        total_balance - lag(total_balance) over (
            partition by customer_id 
            order by month
        ) as balance_growth
    from monthly_balance
),
ranked as (
    select 
        customer_id,
        first_name,
        last_name,
        month,
        balance_growth,
        row_number() over (
            partition by customer_id 
            order by balance_growth desc nulls last
        ) rn
    from growth_calc
)
select 
    customer_id,
    first_name,
    last_name,
    month,
    balance_growth
from ranked
where rn = 1;


-- 14. Hər müştərinin son 1 il ərzində ən çox istifadə edilən əməliyyat növlərini və həmin növlərə görə əməliyyatların sayını 
--     göstərmək.       
with type_count as (
    select 
        c.customer_id,
        c.first_name,
        c.last_name,
        t.transaction_type,
        count(*) as txn_count
    from customers c
    join accounts a on c.customer_id = a.customer_id
    join transactions t on a.account_id = t.account_id
    where t.transaction_date >= add_months(sysdate, -1)
    group by 
        c.customer_id,
        c.first_name,
        c.last_name,
        t.transaction_type
),
ranked as (
    select 
        customer_id,
        first_name,
        last_name,
        transaction_type,
        txn_count,
        row_number() over (
            partition by customer_id 
            order by txn_count desc
        ) rn
    from type_count
)
select 
    customer_id,
    first_name,
    last_name,
    transaction_type,
    txn_count
from ranked
where rn = 1;


-- 15. Son 6 ay ərzində hər müştərinin ən uzun müddətli aktif kreditini tapmaq.
with loan_duration as (
    select 
        c.customer_id,
        c.first_name,
        c.last_name,
        l.loan_id,
        l.loan_type,
        l.loan_amount,
        l.start_date,
        l.end_date,
        (l.end_date - l.start_date) as loan_days
    from customers c
    join loans l on c.customer_id = l.customer_id
    where l.start_date >= add_months(sysdate, -6)
),
ranked as (
    select 
        customer_id,
        first_name,
        last_name,
        loan_id,
        loan_type,
        loan_amount,
        loan_days,
        row_number() over (
            partition by customer_id 
            order by loan_days desc
        ) rn
    from loan_duration
)
select 
    customer_id,
    first_name,
    last_name,
    loan_id,
    loan_type,
    loan_amount,
    loan_days
from ranked
where rn = 1;      


-- 16. Son 1 il ərzində hər müştərinin hər ay ən çox balansı olan hesabını göstərmək.   
with monthly_accounts as (
    select 
        c.customer_id,
        c.first_name,
        c.last_name,
        a.account_id,
        a.account_type,
        trunc(a.date_opened, 'MM') as month,
        a.balance
    from customers c
    join accounts a on c.customer_id = a.customer_id
    where a.date_opened >= add_months(sysdate, -12)
),
ranked as (
    select 
        customer_id,
        first_name,
        last_name,
        account_id,
        account_type,
        month,
        balance,
        row_number() over (
            partition by customer_id, month
            order by balance desc
        ) rn
    from monthly_accounts
)
select 
    customer_id,
    first_name,
    last_name,
    account_id,
    account_type,
    month,
    balance
from ranked
where rn = 1
order by customer_id, month;
   

     




  

