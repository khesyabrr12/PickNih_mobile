export const validateItem = (data: any) => {
  const { category_id, name, description, price_per_day, stock } = data;

  if (
    !category_id ||
    !name ||
    price_per_day === undefined ||
    stock === undefined
  ) {
    return "Kategori, nama, harga, dan stok wajib diisi";
  }

  if (!Number.isInteger(Number(category_id)) || Number(category_id) <= 0) {
    return "Kategori tidak valid";
  }

  if (typeof name !== "string" || name.trim().length < 2) {
    return "Nama barang minimal 2 karakter";
  }

  if (Number(price_per_day) <= 0 || !Number.isFinite(Number(price_per_day))) {
    return "Harga harus lebih dari 0";
  }

  if (!Number.isInteger(Number(stock)) || Number(stock) < 0) {
    return "Stok harus berupa bilangan bulat dan tidak boleh negatif";
  }

  if (description !== undefined && typeof description !== "string") {
    return "Deskripsi harus berupa teks";
  }

  return null;
};
