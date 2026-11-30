import { useCallback, useState } from 'react';
import {
  View, Text, Image, Pressable, StyleSheet, Alert, ActivityIndicator, ScrollView,
} from 'react-native';
import { router, useFocusEffect } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { api } from '../../lib/api';
import { pickAndUploadImage } from '../../lib/upload';

// Today's date as YYYY-MM-DD in the phone's own time zone
function localToday() {
  const d = new Date();
  const pad = (n) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
}

export default function Home() {
  const [outfit, setOutfit] = useState(null);   // today's outfit, if there is one
  const [loading, setLoading] = useState(true);
  const [uploading, setUploading] = useState(false);

  const loadToday = useCallback(async () => {
    try {
      const outfits = await api('/outfits');
      setOutfit(outfits.find((o) => o.worn_on === localToday()) ?? null);
    } catch (err) {
      Alert.alert('Could not load today’s outfit', err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  // Reload when coming back from the post editor or another tab
  useFocusEffect(useCallback(() => { loadToday(); }, [loadToday]));

  // "browse images...": pick a photo, upload it, and save it as today's outfit
  async function browseImages() {
    setUploading(true);
    try {
      const photoUrl = await pickAndUploadImage();
      if (!photoUrl) return; // they cancelled
      const { outfit_id } = await api('/outfits', {
        method: 'POST',
        body: { photo_url: photoUrl, worn_on: localToday() },
      });
      setOutfit({ outfit_id, photo_url: photoUrl, worn_on: localToday() });
    } catch (err) {
      Alert.alert('Could not add your outfit photo', err.message);
    } finally {
      setUploading(false);
    }
  }

  // Edit button: tag items, add a caption and post. Needs a photo first.
  function editOutfit() {
    if (!outfit) {
      Alert.alert('Add a photo first', 'Choose a photo of today’s outfit, then you can tag items and post it.');
      return;
    }
    router.push({ pathname: '/post-editor', params: { outfitId: outfit.outfit_id } });
  }

  return (
    <ScrollView style={styles.screen} contentContainerStyle={styles.content}>
      <View style={styles.titleRow}>
        {/* The post's caption once one is saved in the post editor */}
        <Text style={styles.title}>{outfit?.caption || 'Outfit of the Day'}</Text>
        <Pressable onPress={editOutfit} hitSlop={10} accessibilityLabel="Edit outfit post">
          <Ionicons name="create-outline" size={22} color="#000" />
        </Pressable>
      </View>

      <View style={styles.photoArea}>
        {loading || uploading ? (
          <View style={styles.emptyBox}>
            <ActivityIndicator />
            {uploading && <Text style={styles.hint}>Uploading photo…</Text>}
          </View>
        ) : outfit ? (
          <Pressable onPress={editOutfit} accessibilityLabel="Today’s outfit photo">
            <Image source={{ uri: outfit.photo_url }} style={styles.photo} resizeMode="cover" />
          </Pressable>
        ) : (
          <View style={styles.emptyBox}>
            <Pressable style={styles.smallButton} onPress={browseImages}>
              <Text style={styles.smallButtonText}>browse images...</Text>
            </Pressable>
          </View>
        )}
      </View>

      <Pressable style={styles.wideButton} onPress={() => router.navigate('/wardrobe')}>
        <Text style={styles.wideButtonText}>wardrobe</Text>
      </Pressable>
      <Pressable style={styles.wideButton} onPress={() => router.push('/history')}>
        <Text style={styles.wideButtonText}>history</Text>
      </Pressable>
    </ScrollView>
  );
}

const PHOTO_WIDTH = 240;

const styles = StyleSheet.create({
  screen: { backgroundColor: '#f4f4f4' },
  content: { alignItems: 'center', paddingVertical: 24, paddingHorizontal: 32 },
  titleRow: { flexDirection: 'row', alignItems: 'center', gap: 8, marginBottom: 20 },
  title: { fontSize: 18, fontWeight: '700', fontStyle: 'italic' },
  photoArea: { marginBottom: 32 },
  emptyBox: {
    width: PHOTO_WIDTH,
    aspectRatio: 3 / 4,
    backgroundColor: '#fff',
    alignItems: 'center',
    justifyContent: 'center',
    gap: 8,
  },
  photo: { width: PHOTO_WIDTH, aspectRatio: 3 / 4, backgroundColor: '#e6e6e6' },
  hint: { color: '#555' },
  smallButton: {
    borderWidth: 2,
    borderColor: '#555',
    paddingVertical: 6,
    paddingHorizontal: 10,
    backgroundColor: '#fff',
  },
  smallButtonText: { fontSize: 16, fontWeight: '600' },
  wideButton: {
    alignSelf: 'stretch',
    borderWidth: 2,
    borderColor: '#555',
    backgroundColor: '#fff',
    paddingVertical: 8,
    alignItems: 'center',
    marginBottom: 14,
  },
  wideButtonText: { fontSize: 16, fontWeight: '600' },
});