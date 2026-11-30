import * as ImagePicker from 'expo-image-picker';

const CLOUD = process.env.EXPO_PUBLIC_CLOUDINARY_CLOUD_NAME;
const PRESET = process.env.EXPO_PUBLIC_CLOUDINARY_UPLOAD_PRESET;

// Lets the user take or choose a photo, uploads it to Cloudinary,
// and returns the hosted URL to save in MySQL (or null if they cancel).
//   pickAndUploadImage()          -> photo library
//   pickAndUploadImage('camera')  -> camera
export async function pickAndUploadImage(source = 'library') {
  if (!CLOUD || !PRESET) {
    throw new Error('Cloudinary is not set up. Add the cloud name and upload preset to mobile/.env, then restart Expo.');
  }

  if (source === 'camera') {
    const { granted } = await ImagePicker.requestCameraPermissionsAsync();
    if (!granted) throw new Error('Camera access is needed to take a photo');
  }

  const options = {
    mediaTypes: ['images'],
    quality: 0.7,  // compresses the photo to a smaller JPEG
    base64: true,  // also return the image data as text, for the upload below
  };
  const picked = source === 'camera'
    ? await ImagePicker.launchCameraAsync(options)
    : await ImagePicker.launchImageLibraryAsync(options);
  if (picked.canceled) return null;

  const asset = picked.assets[0];
  if (!asset.base64) throw new Error('Could not read the photo');

  // Expo's fetch doesn't accept React Native's { uri, type, name } file objects,
  // so the photo is sent as a data URI string, which Cloudinary accepts as "file".
  const form = new FormData();
  form.append('file', `data:${asset.mimeType || 'image/jpeg'};base64,${asset.base64}`);
  form.append('upload_preset', PRESET);

  const res = await fetch(`https://api.cloudinary.com/v1_1/${CLOUD}/image/upload`, {
    method: 'POST',
    body: form,
  });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error?.message || 'Image upload failed');
  return data.secure_url;
}
