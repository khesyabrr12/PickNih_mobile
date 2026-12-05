import { RowDataPacket } from "mysql2";

export interface RentalDateRange {
  start: string;
  end: string;
}

export interface StockReservationRow extends RowDataPacket {
  item_id: number | string;
  quantity: number | string;
  rental_start: string;
  rental_end: string;
}

export const stockReservationsQuery = `
  SELECT usage_rows.item_id, usage_rows.quantity,
         DATE_FORMAT(usage_rows.rental_start, '%Y-%m-%d') AS rental_start,
         DATE_FORMAT(usage_rows.rental_end, '%Y-%m-%d') AS rental_end
  FROM (
    SELECT booking_details.item_id, booking_details.quantity,
           bookings.rental_start, bookings.rental_end
    FROM booking_details
    JOIN bookings ON bookings.id = booking_details.booking_id
    WHERE booking_details.item_id IS NOT NULL
      AND bookings.status IN (
        'pending_payment', 'waiting_verification', 'confirmed', 'rented'
      )
      AND bookings.rental_start <= ?
      AND bookings.rental_end >= ?

    UNION ALL

    SELECT package_details.item_id,
           booking_details.quantity * package_details.quantity AS quantity,
           bookings.rental_start, bookings.rental_end
    FROM booking_details
    JOIN bookings ON bookings.id = booking_details.booking_id
    JOIN package_details ON package_details.package_id = booking_details.package_id
    WHERE booking_details.package_id IS NOT NULL
      AND bookings.status IN (
        'pending_payment', 'waiting_verification', 'confirmed', 'rented'
      )
      AND bookings.rental_start <= ?
      AND bookings.rental_end >= ?
  ) AS usage_rows
`;

export const parseRentalDateRange = (
  startValue: unknown,
  endValue: unknown,
): RentalDateRange | null => {
  if (startValue === undefined && endValue === undefined) return null;

  if (
    typeof startValue !== "string" ||
    typeof endValue !== "string" ||
    !isValidDate(startValue) ||
    !isValidDate(endValue)
  ) {
    throw new Error("Tanggal sewa harus menggunakan format YYYY-MM-DD");
  }

  if (endValue < startValue) {
    throw new Error("Tanggal selesai tidak boleh sebelum tanggal mulai");
  }

  return { start: startValue, end: endValue };
};

export const isValidDate = (value: string): boolean => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false;
  const parsed = new Date(`${value}T00:00:00.000Z`);
  return !Number.isNaN(parsed.getTime()) && parsed.toISOString().slice(0, 10) === value;
};

export const calculatePeakReservations = (
  rows: StockReservationRow[],
  range: RentalDateRange,
): Map<number, number> => {
  const eventsByItem = new Map<number, Map<string, number>>();

  for (const row of rows) {
    const itemId = Number(row.item_id);
    const quantity = Number(row.quantity);
    const start = row.rental_start < range.start ? range.start : row.rental_start;
    const end = row.rental_end > range.end ? range.end : row.rental_end;

    if (
      !Number.isInteger(itemId) ||
      !Number.isInteger(quantity) ||
      quantity <= 0 ||
      !isValidDate(row.rental_start) ||
      !isValidDate(row.rental_end) ||
      end < start
    ) {
      throw new Error("Data reservasi stok tidak valid");
    }

    const events = eventsByItem.get(itemId) ?? new Map<string, number>();
    events.set(start, (events.get(start) ?? 0) + quantity);
    const dayAfterEnd = addDays(end, 1);
    events.set(dayAfterEnd, (events.get(dayAfterEnd) ?? 0) - quantity);
    eventsByItem.set(itemId, events);
  }

  const peakByItem = new Map<number, number>();
  for (const [itemId, events] of eventsByItem) {
    let reserved = 0;
    let peak = 0;
    for (const day of [...events.keys()].sort()) {
      reserved += events.get(day)!;
      peak = Math.max(peak, reserved);
    }
    peakByItem.set(itemId, peak);
  }

  return peakByItem;
};

const addDays = (date: string, days: number): string => {
  const parsed = new Date(`${date}T00:00:00.000Z`);
  parsed.setUTCDate(parsed.getUTCDate() + days);
  return parsed.toISOString().slice(0, 10);
};
