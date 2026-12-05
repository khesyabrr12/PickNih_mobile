import cloudinary from "../config/cloudinary";
import { Readable } from "stream";

export const uploadImage = (
  fileBuffer: Buffer,
  folder: string,
): Promise<any> => {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder },
      (error, result) => {
        if (error) {
          reject(error);
        } else {
          resolve(result);
        }
      },
    );

    Readable.from(fileBuffer).pipe(stream);
  });
};

export const deleteImage = async (publicId: string) => {
  return await cloudinary.uploader.destroy(publicId);
};
