-- Триггер 1: контроль пересечения дат бронирования
-- Срабатывает перед каждым INSERT или UPDATE в Bookings.
-- Если на тот же номер уже есть активное бронирование
-- с пересекающимися датами — операция отменяется.
CREATE OR REPLACE FUNCTION check_booking_overlap()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM   Bookings b
        WHERE  b.room_id    = NEW.room_id
          AND  b.booking_id <> COALESCE(NEW.booking_id, 0)
          AND  b.status     IN ('confirmed', 'checked_in')
          AND  b.check_in_date  < NEW.check_out_date
          AND  b.check_out_date > NEW.check_in_date
    ) THEN
        RAISE EXCEPTION 'Номер уже забронирован на указанные даты!';
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_booking_overlap
BEFORE INSERT OR UPDATE ON Bookings
FOR EACH ROW
EXECUTE FUNCTION check_booking_overlap();


-- Триггер 2: статусы номера и бронирования при заселении и выезде
-- Заселение без даты выезда: номер 'occupied', бронь 'checked_in'.
-- Выезд (или занесение уже завершённого заселения): 'available' и 'completed'.
CREATE OR REPLACE FUNCTION update_room_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_room_id INTEGER;
BEGIN
    SELECT room_id INTO v_room_id FROM Bookings WHERE booking_id = NEW.booking_id;

    IF TG_OP = 'INSERT' AND NEW.actual_checkout IS NULL THEN
        UPDATE Rooms    SET status = 'occupied'   WHERE room_id = v_room_id;
        UPDATE Bookings SET status = 'checked_in' WHERE booking_id = NEW.booking_id;
    ELSIF TG_OP = 'INSERT' THEN
        UPDATE Bookings SET status = 'completed'  WHERE booking_id = NEW.booking_id;
    ELSIF OLD.actual_checkout IS NULL AND NEW.actual_checkout IS NOT NULL THEN
        UPDATE Rooms    SET status = 'available'  WHERE room_id = v_room_id;
        UPDATE Bookings SET status = 'completed'  WHERE booking_id = NEW.booking_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_update_room_status
AFTER INSERT OR UPDATE ON CheckIns
FOR EACH ROW
EXECUTE FUNCTION update_room_status();

-- Процедура 1: оформление выезда гостя
-- Принимает ID бронирования, фиксирует время выезда.
-- Триггер trg_update_room_status автоматически обновит
-- статус номера и бронирования.
CREATE OR REPLACE PROCEDURE checkout_guest(p_booking_id INTEGER)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE CheckIns
    SET    actual_checkout = NOW()
    WHERE  booking_id = p_booking_id
      AND  actual_checkout IS NULL;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Активное заселение для бронирования % не найдено',
                        p_booking_id;
    END IF;

    RAISE NOTICE 'Выезд по бронированию % оформлен', p_booking_id;
END;
$$;

-- Вызов: CALL checkout_guest(3);


-- Процедура 2: отмена бронирования
-- Переводит бронирование в статус 'cancelled'.
-- Если гость уже заселён — отмена невозможна.
CREATE OR REPLACE PROCEDURE cancel_booking(p_booking_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(20);
BEGIN
    SELECT status INTO v_status
    FROM   Bookings
    WHERE  booking_id = p_booking_id;

    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Бронирование % не найдено', p_booking_id;
    END IF;

    IF v_status = 'checked_in' THEN
        RAISE EXCEPTION 'Нельзя отменить бронирование: гость уже заселён';
    END IF;

    UPDATE Bookings
    SET    status = 'cancelled'
    WHERE  booking_id = p_booking_id;

    RAISE NOTICE 'Бронирование % отменено', p_booking_id;
END;
$$;

-- Вызов: CALL cancel_booking(5);
