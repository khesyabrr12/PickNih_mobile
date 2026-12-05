export const validatePackage = (data: any) => {
  const { name, description, price, items } = data;

  if (!name || price === undefined || !items) {
    return "Nama, harga, dan isi paket wajib diisi";
  }

  if (typeof name !== "string" || name.trim().length < 2) {
    return "Nama paket minimal 2 karakter";
  }

  if (!Number.isFinite(Number(price)) || Number(price) <= 0) {
    return "Harga paket harus lebih dari 0";
  }

  if (!Array.isArray(items) || items.length === 0) {
    return "Paket harus memiliki minimal 1 barang";
  }

  for (const item of items) {
    if (!Number.isInteger(Number(item.item_id)) || Number(item.item_id) <= 0) {
      return "ID barang tidak valid";
    }

    if (
      !Number.isInteger(Number(item.quantity)) ||
      Number(item.quantity) <= 0
    ) {
      return "Jumlah barang harus lebih dari 0";
    }
  }

  if (description !== undefined && typeof description !== "string") {
    return "Deskripsi harus berupa teks";
  }

  return null;
};
