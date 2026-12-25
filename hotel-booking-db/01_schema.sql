-- Справочник типов номеров
CREATE TABLE RoomTypes (
    type_id         SERIAL        PRIMARY KEY,
    type_name       VARCHAR(50)   NOT NULL,
    description     TEXT,
    price_per_night DECIMAL(10,2) NOT NULL,
    max_guests      INTEGER       NOT NULL DEFAULT 1
);

-- Номера отеля
CREATE TABLE Rooms (
    room_id     SERIAL      PRIMARY KEY,
    room_number INTEGER     NOT NULL UNIQUE,
    type_id     INTEGER     REFERENCES RoomTypes(type_id),
    status      VARCHAR(20) NOT NULL DEFAULT 'available'
);

-- Клиенты
CREATE TABLE Clients (
    client_id     SERIAL       PRIMARY KEY,
    full_name     VARCHAR(100) NOT NULL,
    phone         VARCHAR(20),
    email         VARCHAR(100),
    passport_data VARCHAR(50)  NOT NULL UNIQUE
);

-- Бронирования
CREATE TABLE Bookings (
    booking_id     SERIAL      PRIMARY KEY,
    client_id      INTEGER     REFERENCES Clients(client_id),
    room_id        INTEGER     REFERENCES Rooms(room_id),
    check_in_date  DATE        NOT NULL,
    check_out_date DATE        NOT NULL,
    status         VARCHAR(20) NOT NULL DEFAULT 'confirmed',
    CHECK (check_out_date > check_in_date)
);

-- Гости бронирования — составной первичный ключ
-- (один клиент не может быть добавлен в одно бронирование дважды)
CREATE TABLE BookingGuests (
    booking_id INTEGER NOT NULL REFERENCES Bookings(booking_id),
    client_id  INTEGER NOT NULL REFERENCES Clients(client_id),
    is_main    BOOLEAN NOT NULL DEFAULT false,
    PRIMARY KEY (booking_id, client_id)
);

-- Заселение (фактический заезд/выезд + акт о заселении)
CREATE TABLE CheckIns (
    checkin_id      SERIAL       PRIMARY KEY,
    booking_id      INTEGER      UNIQUE REFERENCES Bookings(booking_id),
    actual_checkin  TIMESTAMP    NOT NULL DEFAULT NOW(),
    actual_checkout TIMESTAMP,
    document_number VARCHAR(50)  NOT NULL UNIQUE,
    issued_by       VARCHAR(100) NOT NULL,
    notes           TEXT
);

-- Оплаты (одно бронирование — несколько платежей)
CREATE TABLE Payments (
    payment_id     SERIAL        PRIMARY KEY,
    booking_id     INTEGER       REFERENCES Bookings(booking_id),
    payment_date   DATE          NOT NULL DEFAULT CURRENT_DATE,
    amount         DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    payment_method VARCHAR(50)   NOT NULL
);

-- Справочник дополнительных услуг
CREATE TABLE Services (
    service_id   SERIAL        PRIMARY KEY,
    service_name VARCHAR(100)  NOT NULL,
    description  TEXT,
    price        DECIMAL(10,2) NOT NULL
);

-- Оказанные услуги — составной первичный ключ
-- (одна и та же услуга при одном заселении в разные даты —
--  разные строки, поэтому в ключ включена дата)
CREATE TABLE CheckInServices (
    checkin_id   INTEGER       NOT NULL REFERENCES CheckIns(checkin_id),
    service_id   INTEGER       NOT NULL REFERENCES Services(service_id),
    service_date DATE          NOT NULL,
    quantity     INTEGER       NOT NULL DEFAULT 1,
    total_price  DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (checkin_id, service_id, service_date)
);
