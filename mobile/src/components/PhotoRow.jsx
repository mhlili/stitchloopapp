import { useState } from 'react';
import {
  View, Text, Image, Pressable, ScrollView, StyleSheet, Alert, ActivityIndicator,
} from 'react-native';
import { Ionicons } from '@expo/vector-icons';
import { pickAndUploadImage } from '../lib/upload';

// A sideways row of an item's photos with an "Add photo" tile at the end.
// Used by add-item.jsx and edit-item/[id].jsx.
//   photos     the list of Cloudinary URLs (the first one is the main photo)
//   onChange   called with the new list when a photo is added or removed
//   onUploadingChange  optional, told true/false while a photo is uploading

const PLUM = '#3b2335';

export default function PhotoRow({ photos, onChange, onUploadingChange }) {
  const [uploading, setUploading] = useState(false);

  function setBusy(value) {
    setUploading(value);
    onUploadingChange?.(value);
  }

  async function addPhoto(source) {
    setBusy(true);
    try {
      const url = await pickAndUploadImage(source);   // null if they cancel
      if (url) onChange([...photos, url]);
    } catch (err) {
      Alert.alert('Could not add the photo', err.message);
    } finally {
      setBusy(false);
    }
  }

  function choosePhoto() {
    Alert.alert('Add a photo', undefined, [
      { text: 'Take Photo', onPress: () => addPhoto('camera') },
      { text: 'Choose from Library', onPress: () => addPhoto('library') },
      { text: 'Cancel', style: 'cancel' },
    ]);
  }

  // Move a photo to the front so it becomes the main photo
  function makeMain(url) {
    onChange([url, ...photos.filter((p) => p !== url)]);
  }

  return (
    <ScrollView horizontal showsHorizontalScrollIndicator={false} contentContainerStyle={styles.row}>
      {photos.map((url, i) => (
        <View key={url}>
          <Pressable onPress={() => i > 0 && makeMain(url)} accessibilityLabel={i === 0 ? 'Main photo' : 'Make main photo'}>
            <Image source={{ uri: url }} style={styles.photo} resizeMode="cover" />
          </Pressable>
          <Text style={[styles.label, i === 0 ? styles.mainLabel : styles.tapLabel]}>
            {i === 0 ? 'main' : 'tap for main'}
          </Text>
          <Pressable
            style={styles.remove}
            onPress={() => onChange(photos.filter((p) => p !== url))}
            hitSlop={8}
            accessibilityLabel="Remove photo"
          >
            <Ionicons name="close-circle" size={24} color="#000" />
          </Pressable>
        </View>
      ))}

      <Pressable style={[styles.photo, styles.add]} onPress={choosePhoto} disabled={uploading}>
        {uploading
          ? <ActivityIndicator color={PLUM} />
          : (
            <>
              <Ionicons name="camera-outline" size={28} color={PLUM} />
              <Text style={styles.addText}>{photos.length ? 'Add another' : 'Add photo'}</Text>
            </>
          )}
      </Pressable>
    </ScrollView>
  );
}

const SIZE = 110;

const styles = StyleSheet.create({
  row: { gap: 10, paddingTop: 10, paddingRight: 10 },
  photo: { width: SIZE, height: SIZE, backgroundColor: '#fff' },
  label: {
    position: 'absolute', bottom: 4, left: 4,
    fontSize: 10, fontWeight: '700', paddingHorizontal: 5, paddingVertical: 1,
  },
  mainLabel: { backgroundColor: PLUM, color: '#fff' },
  tapLabel: { backgroundColor: 'rgba(255,255,255,0.85)', color: PLUM },
  remove: { position: 'absolute', top: -10, right: -10, backgroundColor: '#fff', borderRadius: 12 },
  add: {
    alignItems: 'center', justifyContent: 'center', gap: 4,
    borderWidth: 2, borderColor: PLUM, borderStyle: 'dashed',
  },
  addText: { color: PLUM, fontSize: 12, fontWeight: '600' },
});
