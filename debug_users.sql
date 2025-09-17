-- Debug: Cek semua data users
SELECT * FROM users;

-- Debug: Cek format nomor telepon yang ada
SELECT phone, LENGTH(phone) as phone_length FROM users;