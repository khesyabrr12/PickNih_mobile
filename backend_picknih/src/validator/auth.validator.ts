export const validateRegister = (data: any) => {
  const { name, email, password, phone, address } = data;

  if (!name || !email || !password) {
    return "Nama, email, dan password wajib diisi";
  }

  if (typeof name !== "string" || name.trim().length < 2) {
    return "Nama minimal 2 karakter";
  }

  if (typeof email !== "string" || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return "Format email tidak valid";
  }

  if (typeof password !== "string" || password.length < 8) {
    return "Password minimal 8 karakter";
  }

  if (phone !== undefined && typeof phone !== "string") {
    return "Nomor telepon harus berupa teks";
  }

  if (address !== undefined && typeof address !== "string") {
    return "Alamat harus berupa teks";
  }

  return null;
};

export const validateLogin = (data: any) => {
  const { email, password } = data;

  if (!email || !password) {
    return "Email dan password wajib diisi";
  }

  if (typeof email !== "string" || typeof password !== "string") {
    return "Email dan password harus berupa teks";
  }

  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return "Format email tidak valid";
  }

  return null;
};
