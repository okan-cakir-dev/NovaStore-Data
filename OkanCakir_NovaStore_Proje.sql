-- ==========================================================
-- ÖÐRENCÝ: Okan Çakýr
-- PROJE: NovaStore E-Ticaret Veri Yönetim Sistemi (Full Stack)
-- TARÝH: 15.02.2026
-- AÇIKLAMA: Bu proje, temel isterlere ek olarak; Otomasyon (Trigger), 
-- Güvenlik (Loglama/Transaction) ve Veri Bütünlüðü (Soft Delete) 
-- yapýlarý ile profesyonel standartlarda geliþtirilmiþtir.
-- ==========================================================

-- 1. VERÝ TABANI KURULUMU (SIFIRDAN)
USE master;
GO

IF EXISTS (SELECT * FROM sys.databases WHERE name = 'NovaStoreDB')
BEGIN
    ALTER DATABASE NovaStoreDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE NovaStoreDB;
END
GO

CREATE DATABASE NovaStoreDB;
GO
USE NovaStoreDB;
GO

-- ==========================================================
-- BÖLÜM 1: TABLO TASARIMLARI (DDL)
-- ==========================================================

-- A. Categories (Kategoriler)
CREATE TABLE Categories (
    CategoryID INT PRIMARY KEY IDENTITY(1,1),
    CategoryName NVARCHAR(50) NOT NULL
);

-- B. Customers (Müþteriler)
CREATE TABLE Customers (
    CustomerID INT PRIMARY KEY IDENTITY(1,1),
    FullName NVARCHAR(50) NOT NULL,
    City NVARCHAR(20),
    Email NVARCHAR(100) UNIQUE
);

-- C. Products (Ürünler)
CREATE TABLE Products (
    ProductID INT PRIMARY KEY IDENTITY(1,1),
    ProductName NVARCHAR(100) NOT NULL,
    Price DECIMAL(10,2) NOT NULL CHECK (Price >= 0),
    Stock INT DEFAULT 0,
    CategoryID INT FOREIGN KEY REFERENCES Categories(CategoryID),
    IsActive BIT DEFAULT 1
);

-- D. Orders (Sipariþler)
CREATE TABLE Orders (
    OrderID INT PRIMARY KEY IDENTITY(1,1),
    CustomerID INT FOREIGN KEY REFERENCES Customers(CustomerID),
    OrderDate DATETIME DEFAULT GETDATE(),
    TotalAmount DECIMAL(10,2) DEFAULT 0
);

-- E. OrderDetails (Sipariþ Detaylarý)
CREATE TABLE OrderDetails (
    DetailID INT PRIMARY KEY IDENTITY(1,1),
    OrderID INT FOREIGN KEY REFERENCES Orders(OrderID),
    ProductID INT FOREIGN KEY REFERENCES Products(ProductID),
    Quantity INT CHECK (Quantity > 0)
);

-- F. PriceChangeLogs (EKSTRA: Fiyat Deðiþim Loglarý)
CREATE TABLE PriceChangeLogs (
    LogID INT PRIMARY KEY IDENTITY(1,1),
    ProductID INT,
    OldPrice DECIMAL(10,2),
    NewPrice DECIMAL(10,2),
    ChangeDate DATETIME DEFAULT GETDATE()
);

-- ==========================================================
-- BÖLÜM 2: OTOMASYON VE TETÝKLEYÝCÝLER (TRIGGERS)
-- ==========================================================

GO
CREATE TRIGGER trg_StokDusur
ON OrderDetails
AFTER INSERT
AS
BEGIN
    UPDATE Products
    SET Stock = Stock - i.Quantity
    FROM Products P
    INNER JOIN inserted i ON P.ProductID = i.ProductID;
END;
GO

GO
CREATE TRIGGER trg_FiyatTakip
ON Products
AFTER UPDATE
AS
BEGIN
    IF UPDATE(Price)
    BEGIN
        INSERT INTO PriceChangeLogs (ProductID, OldPrice, NewPrice)
        SELECT d.ProductID, d.Price, i.Price
        FROM deleted d
        INNER JOIN inserted i ON d.ProductID = i.ProductID;
    END
END;
GO

-- ==========================================================
-- BÖLÜM 3: VERÝ GÝRÝÞÝ (DML - INSERT)
-- ==========================================================

INSERT INTO Categories (CategoryName) VALUES ('Elektronik'), ('Giyim'), ('Kitap'), ('Kozmetik'), ('Ev ve Yaþam');

INSERT INTO Products (ProductName, Price, Stock, CategoryID) VALUES 
('iPhone 15 Pro', 75000, 20, 1),
('Samsung S24', 45000, 15, 1),
('MacBook Air', 50000, 10, 1),
('Levi''s Kot', 1500, 50, 2),
('Nike T-Shirt', 800, 100, 2),
('Adidas Ayakkabý', 3500, 30, 2),
('Suç ve Ceza', 250, 200, 3),
('Harry Potter', 450, 50, 3),
('Nemlendirici', 600, 25, 4),
('Parfüm', 2500, 15, 4),
('Kahve Makinesi', 4000, 12, 5),
('Nevresim Takýmý', 1200, 40, 5);

INSERT INTO Customers (FullName, City, Email) VALUES 
('Ahmet Yýlmaz', 'Ýstanbul', 'ahmet@mail.com'),
('Okan Çakýr', 'Edirne', 'okan@mail.com'),
('Ayþe Demir', 'Ankara', 'ayse@mail.com'),
('Mehmet Kaya', 'Ýzmir', 'mehmet@mail.com'),
('Fatma Çelik', 'Bursa', 'fatma@mail.com');

INSERT INTO Orders (CustomerID, OrderDate, TotalAmount) VALUES (1, '2024-02-01', 78500);
INSERT INTO OrderDetails (OrderID, ProductID, Quantity) VALUES (1, 1, 1);
INSERT INTO OrderDetails (OrderID, ProductID, Quantity) VALUES (1, 6, 1);

INSERT INTO Orders (CustomerID, OrderDate, TotalAmount) VALUES (2, '2026-02-12', 50000);
INSERT INTO OrderDetails (OrderID, ProductID, Quantity) VALUES (2, 3, 1);

INSERT INTO Orders (CustomerID, OrderDate, TotalAmount) VALUES (3, '2024-02-10', 4000);
INSERT INTO OrderDetails (OrderID, ProductID, Quantity) VALUES (3, 11, 1);

-- ==========================================================
-- BÖLÜM 4: SORGULAR VE RAPORLAMA (ANALÝZ)
-- ==========================================================

-- Soru 1: Stok miktarý 20'den az olan kritik ürünler
SELECT ProductName, Stock 
FROM Products 
WHERE Stock < 20 
ORDER BY Stock DESC;

-- Soru 2: Müþteri Sipariþ Geçmiþi
SELECT 
    C.FullName AS Musteri,
    C.City AS Sehir,
    O.OrderDate AS Tarih,
    O.TotalAmount AS Tutar
FROM Customers C
INNER JOIN Orders O ON C.CustomerID = O.CustomerID;

-- Soru 3: Ahmet Yýlmaz neler aldý? (Detaylý Döküm)
SELECT 
    C.FullName AS Musteri,
    P.ProductName AS Urun,
    P.Price AS BirimFiyat,
    CAT.CategoryName AS Kategori
FROM Customers C
JOIN Orders O ON C.CustomerID = O.CustomerID
JOIN OrderDetails OD ON O.OrderID = OD.OrderID
JOIN Products P ON OD.ProductID = P.ProductID
JOIN Categories CAT ON P.CategoryID = CAT.CategoryID
WHERE C.FullName = 'Ahmet Yýlmaz';

-- Soru 4: Kategori Bazlý Ürün Sayýlarý
SELECT 
    CAT.CategoryName, 
    COUNT(P.ProductID) AS UrunSayisi
FROM Categories CAT
LEFT JOIN Products P ON CAT.CategoryID = P.CategoryID
GROUP BY CAT.CategoryName;

-- Soru 5: Ciro Analizi (En Deðerli Müþteriler)
SELECT 
    C.FullName, 
    SUM(O.TotalAmount) AS ToplamHarcama
FROM Customers C
JOIN Orders O ON C.CustomerID = O.CustomerID
GROUP BY C.FullName
ORDER BY ToplamHarcama DESC;

-- Soru 6: Sipariþlerin Üzerinden Geçen Gün Sayýsý
SELECT 
    OrderID, 
    OrderDate, 
    DATEDIFF(DAY, OrderDate, GETDATE()) AS GunOnce
FROM Orders;

-- ==========================================================
-- BÖLÜM 5: ÝLERÝ SEVÝYE GELÝÞTÝRMELER (VIEWS & PROCS)
-- ==========================================================

GO
CREATE VIEW vw_SiparisOzet AS
SELECT 
    C.FullName AS Musteri,
    O.OrderDate AS Tarih,
    P.ProductName AS Urun,
    OD.Quantity AS Adet
FROM Customers C
JOIN Orders O ON C.CustomerID = O.CustomerID
JOIN OrderDetails OD ON O.OrderID = OD.OrderID
JOIN Products P ON OD.ProductID = P.ProductID;
GO

GO
CREATE PROCEDURE sp_HizliSiparis
    @MusteriID INT,
    @UrunID INT,
    @Adet INT
AS
BEGIN
    DECLARE @Fiyat DECIMAL(10,2);
    DECLARE @YeniSiparisID INT;
    SELECT @Fiyat = Price FROM Products WHERE ProductID = @UrunID;
    INSERT INTO Orders (CustomerID, OrderDate, TotalAmount) VALUES (@MusteriID, GETDATE(), @Fiyat * @Adet);
    SET @YeniSiparisID = SCOPE_IDENTITY();
    INSERT INTO OrderDetails (OrderID, ProductID, Quantity) VALUES (@YeniSiparisID, @UrunID, @Adet);
    PRINT 'Sipariþ Oluþturuldu. ID: ' + CAST(@YeniSiparisID AS NVARCHAR(10));
END;
GO

GO
CREATE PROCEDURE sp_UrunuCopeAt
    @UrunID INT
AS
BEGIN
    UPDATE Products SET IsActive = 0 WHERE ProductID = @UrunID;
    PRINT 'Ürün veritabanýndan silinmedi, Arþive (Pasif) gönderildi.';
END;
GO

GO
CREATE FUNCTION fn_UrunAra (@Kelime NVARCHAR(50))
RETURNS TABLE
AS
RETURN
(
    SELECT ProductID, ProductName, Price, Stock 
    FROM Products
    WHERE ProductName LIKE '%' + @Kelime + '%' AND IsActive = 1
);
GO

GO
CREATE PROCEDURE sp_GuvenliSiparis
    @MusteriID INT,
    @UrunID INT,
    @Adet INT
AS
BEGIN
    BEGIN TRY
        BEGIN TRANSACTION 
            DECLARE @Stok INT;
            SELECT @Stok = Stock FROM Products WHERE ProductID = @UrunID;
            IF @Stok < @Adet
            BEGIN
                PRINT 'HATA: Yetersiz Stok!';
                ROLLBACK;
                RETURN;
            END
            EXEC sp_HizliSiparis @MusteriID, @UrunID, @Adet;
        COMMIT; 
        PRINT 'Güvenli Ýþlem Baþarýlý.';
    END TRY
    BEGIN CATCH
        ROLLBACK; 
        PRINT 'SÝSTEM HATASI: Ýþlem iptal edildi.';
    END CATCH
END;
GO

-- ==========================================================
-- BÖLÜM 6: TESTLER VE YEDEKLEME
-- ==========================================================

EXEC sp_GuvenliSiparis 2, 2, 1;
UPDATE Products SET Price = 80000 WHERE ProductName = 'iPhone 15 Pro';
BACKUP DATABASE NovaStoreDB TO DISK = 'C:\Yedek\NovaStoreDB.bak';