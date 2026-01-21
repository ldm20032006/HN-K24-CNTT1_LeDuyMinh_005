
--  Phần 1: Tạo CSDL
create database course_management;
use course_management;

-- Bảng 1: students
create table students (
    student_id char(5) primary key,
    full_name varchar(100) not null,
    email varchar(100) not null unique,
    phone varchar(15),
    balance decimal(12,2) default 0 check (balance >= 0)
);

-- Bảng 2: student_profiles
create table student_profiles (
    profile_id char(5) primary key,
    student_id char(5) unique,
    address varchar(255),
    education_level enum('College','University','Other'),
    bio text,
    constraint fk_profile_student
        foreign key (student_id)
        references students(student_id)
        on delete cascade
);

-- Bảng 3: courses
create table courses (
    course_id char(5) primary key,
    course_name varchar(100) not null,
    description text,
    price decimal(12,2) check (price >= 0),
    duration int,
    status enum('Active','Inactive') default 'Active'
);

 --  Bảng 4: enrollments
create table enrollments (
    enrollment_id char(5) primary key,
    student_id char(5),
    course_id char(5),
    enrollment_date date default (current_date),
    status enum('Active','Pending','Cancelled') default 'Pending',
    constraint fk_enroll_student foreign key (student_id)
        references students(student_id),
    constraint fk_enroll_course foreign key (course_id)
        references courses(course_id)
);


--  Bảng 5: payments
create table payments (
    payment_id char(5) primary key,
    enrollment_id char(5),
    amount decimal(12,2) check (amount > 0),
    payment_date date default (current_date),
    payment_method enum('Credit Card','Bank Transfer','Cash'),
    constraint fk_payment_enroll foreign key (enrollment_id)
        references enrollments(enrollment_id)
);

-- Phần 1.2: Insert dữ liệu

-- Students
insert into students values
('1','Nguyen Van A','anv@gmail.com','901111111',5000000),
('2','Tran Thi B','btt@yahoo.com','902222222',0),
('3','Le Van C','cle@gmail.com','903333333',1200000),
('4','Pham Thi D','dpham@hotmail.com','904444444',200000),
('5','Hoang Van E','ehoang@gmail.com','905555555',10000000);

-- student_profiles
insert into student_profiles values
('101','1','Ha Noi','University','Yeu thich lap trinh'),
('102','2','Da Nang','High School','Muon hoc thiet ke'),
('103','3','HCM','Master','Chuyen gia du lieu'),
('104','4','Can Tho','College','Nguoi moi bat dau'),
('105','5','Hai Phong','PhD','Nghien cuu sinh');

-- courses
insert into courses values
('1','Fullstack Java','2000000,40','Active'),
('2','Python for Data Science', 1500000,30,'Active'),
('3','ReactJS Advanced',1200000,20,'Inactive'),
('4','Graphic Design Basic',800000,15,'Active'),
('5','MySQL Database Master',500000,10,'Inactive');

-- enrollments
insert into enrollments values
('1001','1','1','10/15/2023','Active'),
('1002','2','4','11/20/2023','Active'),
('1003','1','2','1/5/2024','Pending'),
('1004','3','5','12/12/2023','Cancelled'),
('1005','4','1','1/18/2024','Active');

-- payments
insert into payments values
('501','1001',2000000,'10/15/2023','Banking'),
('502','1002',800000,'11/20/2023','Credit Card'),
('503','1005',2000000,'1/18/2024','Wallet'),
('504','1004',500000,'12/12/2023','Banking'),
('505','1001',0,'10/16/2023','Voucher');

-- update-delete

-- Giảm 10% khóa học Inactive 
update courses
set price = price * 0.9
where status = 'Inactive';

-- Xóa đăng ký bị Cancelled trước 01/01/2024 
delete from enrollments
where status = 'Cancelled'
and enrollment_date < '2024-01-01';

 --  Phần 2: Truy vấn cơ bản

-- Câu 1 
select course_name, price, duration
from courses
where price > 1000000 and duration > 30;

-- Câu 2 
select full_name, email
from students
where email like '%@gmail.com'
and balance > 500000;

-- Câu 3 
select course_name, price
from courses
order by price desc
limit 3 offset 1;

--  Phần 3: Truy vấn nâg cao

-- Câu 1 
select s.full_name, c.course_name, e.enrollment_date, e.status
from enrollments e
join students s on e.student_id = s.student_id
join courses c on e.course_id = c.course_id
where e.status = 'Active';

-- Câu 2 
select payment_method, sum(amount) as total_revenue
from payments
group by payment_method
having sum(amount) > 2000000;

-- Câu 3 
select c.course_name
from courses c
left join enrollments e on c.course_id = e.course_id
where e.course_id is null;

--  Phần 4: Index và view cao

-- Index 
create index idx_student_email
on students(email);

-- View
create view vw_student_enrollments as
select 
    s.student_id,
    s.full_name,
    count(e.enrollment_id) as total_active_courses,
    coalesce(sum(p.amount),0) as total_paid
from students s
left join enrollments e 
    on s.student_id = e.student_id and e.status = 'Active'
left join payments p 
    on e.enrollment_id = p.enrollment_id
group by s.student_id, s.full_name;

-- Phần 5: Trigger

delimiter //

-- Trigger cập nhật trạng thái Enrollment 
create trigger trg_after_payment_insert
after insert on payments
for each row
begin
    update enrollments
    set status = 'Active'
    where enrollment_id = new.enrollment_id;
end//

-- Trigger chống đăng ký trùng 
create trigger trg_prevent_duplicate_enrollment
before insert on enrollments
for each row
begin
    if exists (
        select 1 from enrollments
        where student_id = new.student_id
        and course_id = new.course_id
        and status in ('Active','Pending')
    ) then
        signal sqlstate '45000'
        set message_text = 'Học viên đã đăng ký khóa học này rồi';
    end if;
end//

delimiter ;

-- Phần 6: Stored Procedure

