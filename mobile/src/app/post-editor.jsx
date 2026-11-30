import { useCallback, useEffect, useRef, useState } from 'react';
import {
  View, Text, TextInput, Image, Pressable, StyleSheet, Alert,
  ActivityIndicator, ScrollView, KeyboardAvoidingView, Platform,
} from 'react-native';
import { router, useLocalSearchParams, useNavigation } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { api } from '../lib/api';
import { pickAndUploadImage } from '../lib/upload';
import TagSheet from '../components/TagSheet';

const idsKey = (ids) => [...ids].sort((a, b) => a - b).join(',');

export default function PostEditor() {
  const { outfitId } = useLocalSearchParams();
  const navigation = useNavigation();
  const insets = useSafeAreaInsets();

  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [uploading, setUploading] = useState(false);

  const [photoUrl, setPhotoUrl] = useState(null);
  const [caption, setCaption] = useState('');
  const [selectedIds, setSelectedIds] = useState([]);
  const [original, setOriginal] = useState(null); // what was loaded, to detect changes

  const [sheetOpen, setSheetOpen] = useState(false);
  const [wardrobe, setWardrobe] = useState(null);  // loaded the first time the sheet opens

  // Load the outfit
  useEffect(() => {
    api(`/outfits/${outfitId}`)
      .then((outfit) => {
        const ids = outfit.items.map((i) => i.item_id);
        setPhotoUrl(outfit.photo_url);
        setCaption(outfit.caption ?? '');
        setSelectedIds(ids);
        setOriginal({ photoUrl: outfit.photo_url, caption: outfit.caption ?? '', ids: idsKey(ids) });
      })
      .catch((err) => {
        Alert.alert('Could not open this outfit', err.message);
        router.back();
      })
      .finally(() => setLoading(false));
  }, [outfitId]);

  const dirty = original !== null && (
    photoUrl !== original.photoUrl ||
    caption.trim() !== original.caption.trim() ||
    idsKey(selectedIds) !== original.ids
  );

  // Refs let the leave-screen listener below always see the latest values
  const dirtyRef = useRef(false);
  const leavingRef = useRef(false);
  const saveRef = useRef(null);
  dirtyRef.current = dirty;

  async function save(leaveAction) {
    setSaving(true);
    try {
      await api(`/outfits/${outfitId}`, {
        method: 'PUT',
        body: { photo_url: photoUrl, caption, item_ids: selectedIds },
      });
      leavingRef.current = true;
      if (leaveAction) navigation.dispatch(leaveAction);
      else router.back();
    } catch (err) {
      Alert.alert('Could not save this outfit', err.message);
    } finally {
      setSaving(false);
    }
  }
  saveRef.current = save;

  // Leaving with unsaved changes (Back button, swipe back, Android back) asks first
  useEffect(() => {
    return navigation.addListener('beforeRemove', (e) => {
      if (!dirtyRef.current || leavingRef.current) return;
      e.preventDefault();
      Alert.alert('Save your changes?', 'Your edits to this outfit haven’t been saved.', [
        { text: 'Keep editing', style: 'cancel' },
        {
          text: 'Discard',
          style: 'destructive',
          onPress: () => {
            leavingRef.current = true;
            navigation.dispatch(e.data.action);
          },
        },
        { text: 'Save', onPress: () => saveRef.current(e.data.action) },
      ]);
    });
  }, [navigation]);

  async function changePhoto() {
    setUploading(true);
    try {
      const url = await pickAndUploadImage();
      if (url) setPhotoUrl(url);
    } catch (err) {
      Alert.alert('Could not change the photo', err.message);
    } finally {
      setUploading(false);
    }
  }

  const openTags = useCallback(() => {
    setSheetOpen(true);
    if (wardrobe === null) {
      api('/items')
        .then(setWardrobe)
        .catch((err) => {
          setWardrobe([]);
          Alert.alert('Could not load your wardrobe', err.message);
        });
    }
  }, [wardrobe]);

  function toggleItem(itemId) {
    setSelectedIds((prev) =>
      prev.includes(itemId) ? prev.filter((id) => id !== itemId) : [...prev, itemId]
    );
  }

  if (loading) {
    return <View style={styles.center}><ActivityIndicator /></View>;
  }

  return (
    <KeyboardAvoidingView
      style={styles.screen}
      behavior={Platform.OS === 'ios' ? 'padding' : undefined}
    >
      <View style={[styles.topBar, { paddingTop: insets.top + 8 }]}>
        <Pressable style={styles.back} onPress={() => router.back()} hitSlop={10}>
          <Ionicons name="arrow-back" size={22} color="#000" />
          <Text style={styles.backText}>Back</Text>
        </Pressable>
      </View>

      <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
        <TextInput
          style={styles.titleInput}
          value={caption}
          onChangeText={setCaption}
          placeholder="Outfit of the Day"
          placeholderTextColor="#000"
          maxLength={120}
          returnKeyType="done"
          accessibilityLabel="Outfit caption"
        />

        <View style={styles.photoWrap}>
          <Image source={{ uri: photoUrl }} style={styles.photo} resizeMode="cover" />
          {uploading && (
            <View style={styles.photoOverlay}><ActivityIndicator color="#fff" /></View>
          )}

          <Pressable
            style={styles.done}
            onPress={() => save(null)}
            disabled={saving || uploading}
            accessibilityLabel="Save outfit"
          >
            {saving
              ? <ActivityIndicator color="#fff" />
              : <Ionicons name="checkmark" size={26} color="#fff" />}
          </Pressable>
        </View>

        <View style={styles.tools}>
          <Pressable onPress={changePhoto} disabled={uploading} hitSlop={10} accessibilityLabel="Change photo">
            <Ionicons name="cloud-upload" size={32} color="#000" />
          </Pressable>
          <Pressable onPress={openTags} hitSlop={10} accessibilityLabel={`Tag wardrobe items, ${selectedIds.length} tagged`}>
            <Ionicons name="shirt" size={32} color="#000" />
            {selectedIds.length > 0 && (
              <View style={styles.badge}><Text style={styles.badgeText}>{selectedIds.length}</Text></View>
            )}
          </Pressable>
        </View>
      </ScrollView>

      <TagSheet
        visible={sheetOpen}
        onClose={() => setSheetOpen(false)}
        title="Wardrobe"
        items={wardrobe ?? []}
        loading={wardrobe === null}
        selectedIds={selectedIds}
        onToggle={toggleItem}
        emptyText="Your wardrobe is empty. Add items from the wardrobe tab, then tag them here."
      />
    </KeyboardAvoidingView>
  );
}

const PHOTO_WIDTH = 250;

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  center: { flex: 1, alignItems: 'center', justifyContent: 'center', backgroundColor: '#f4f4f4' },
  topBar: { paddingHorizontal: 18, paddingBottom: 8 },
  back: { flexDirection: 'row', alignItems: 'center', gap: 6, alignSelf: 'flex-start' },
  backText: { fontSize: 17, fontWeight: '700' },
  content: { alignItems: 'center', paddingTop: 16, paddingBottom: 40 },
  titleInput: {
    fontSize: 18,
    fontWeight: '700',
    fontStyle: 'italic',
    textAlign: 'center',
    minWidth: 220,
    paddingVertical: 6,
    marginBottom: 16,
  },
  photoWrap: { width: PHOTO_WIDTH },
  photo: { width: PHOTO_WIDTH, aspectRatio: 3 / 4, backgroundColor: '#e6e6e6' },
  photoOverlay: {
    ...StyleSheet.absoluteFillObject,
    backgroundColor: 'rgba(0,0,0,0.35)',
    alignItems: 'center',
    justifyContent: 'center',
  },
  done: {
    position: 'absolute',
    top: -14,
    right: -14,
    width: 40,
    height: 40,
    borderRadius: 20,
    backgroundColor: '#000',
    alignItems: 'center',
    justifyContent: 'center',
  },
  tools: { flexDirection: 'row', gap: 48, marginTop: 24 },
  badge: {
    position: 'absolute',
    top: -6,
    right: -10,
    minWidth: 18,
    height: 18,
    borderRadius: 9,
    backgroundColor: '#000',
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: 4,
  },
  badgeText: { color: '#fff', fontSize: 11, fontWeight: '700' },
});