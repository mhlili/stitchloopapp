import { useState } from 'react';
import {
  View, Text, TextInput, Pressable, ScrollView, StyleSheet, Alert,
  ActivityIndicator, KeyboardAvoidingView, Platform,
} from 'react-native';
import { router } from 'expo-router';
import AppHeader from '../components/AppHeader';
import PhotoRow from '../components/PhotoRow';
import { api } from '../lib/api';

// Add a new item to the wardrobe. Photos upload straight to Cloudinary
// (lib/upload.js); only their URLs are sent to POST /items, which saves
// the item, its photos and its tags in one transaction.

const PLUM = '#3b2335';

// Same fields as the edit screen. maxLength matches each VARCHAR in schema.sql.
const FIELDS = [
  { key: 'item_name', label: 'Name *', maxLength: 100, placeholder: 'e.g. Denim Jacket' },
  { key: 'brand', label: 'Brand', maxLength: 100 },
  { key: 'category', label: 'Category', maxLength: 50, placeholder: 'tops, bottoms, shoes...' },
  { key: 'color', label: 'Color', maxLength: 50 },
  { key: 'size', label: 'Size', maxLength: 20 },
];

const EMPTY = {
  item_name: '', brand: '', category: '', color: '', size: '',
  purchase_price: '', tags: '', notes: '',
};

// '' or only spaces -> null, so the database stores NULL instead of an empty string
const clean = (v) => (v.trim() === '' ? null : v.trim());

export default function AddItem() {
  const [form, setForm] = useState(EMPTY);
  const [photos, setPhotos] = useState([]);       // Cloudinary URLs, first one is the main photo
  const [uploading, setUploading] = useState(false);
  const [saving, setSaving] = useState(false);

  const set = (key) => (value) => setForm((prev) => ({ ...prev, [key]: value }));

  async function save() {
    if (!form.item_name.trim()) {
      Alert.alert('Name is required', 'Give this item a name before saving.');
      return;
    }

    let price = null;
    if (form.purchase_price.trim() !== '') {
      price = Number(form.purchase_price);
      if (!Number.isFinite(price) || price < 0) {
        Alert.alert('Check the price', 'Enter a number like 25 or 19.99, or leave it blank.');
        return;
      }
      price = Math.round(price * 100) / 100;
    }

    setSaving(true);
    try {
      await api('/items', {
        method: 'POST',
        body: {
          item_name: form.item_name.trim(),
          brand: clean(form.brand),
          category: clean(form.category),
          color: clean(form.color),
          size: clean(form.size),
          notes: clean(form.notes),
          purchase_price: price,
          image_urls: photos,
          tags: form.tags.split(',').map((t) => t.trim()).filter(Boolean),
        },
      });
      router.back();   // the Wardrobe tab reloads itself and shows the new item
    } catch (err) {
      Alert.alert('Could not save this item', err.message);
    } finally {
      setSaving(false);
    }
  }

  const busy = uploading || saving;

  return (
    <View style={styles.screen}>
      <AppHeader showBack />

      <KeyboardAvoidingView
        style={styles.screen}
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
      >
        <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
          <Text style={styles.title}>Add Item</Text>

          {/* Photos: the first one is the main photo shown in the wardrobe grid */}
          <PhotoRow photos={photos} onChange={setPhotos} onUploadingChange={setUploading} />

          {FIELDS.map((f) => (
            <View key={f.key} style={styles.field}>
              <Text style={styles.label}>{f.label}</Text>
              <TextInput
                style={styles.input}
                value={form[f.key]}
                onChangeText={set(f.key)}
                maxLength={f.maxLength}
                placeholder={f.placeholder}
              />
            </View>
          ))}

          <View style={styles.field}>
            <Text style={styles.label}>Price paid ($)</Text>
            <TextInput
              style={styles.input}
              value={form.purchase_price}
              onChangeText={set('purchase_price')}
              keyboardType="decimal-pad"
              placeholder="Leave blank if you don't know"
            />
          </View>

          <View style={styles.field}>
            <Text style={styles.label}>Tags (separate with commas)</Text>
            <TextInput
              style={styles.input}
              value={form.tags}
              onChangeText={set('tags')}
              autoCapitalize="none"
              placeholder="vintage, summer"
            />
          </View>

          <View style={styles.field}>
            <Text style={styles.label}>Notes</Text>
            <TextInput
              style={[styles.input, styles.notes]}
              value={form.notes}
              onChangeText={set('notes')}
              multiline
            />
          </View>

          <Pressable style={[styles.saveButton, busy && styles.disabled]} onPress={save} disabled={busy}>
            {saving
              ? <ActivityIndicator color="#fff" />
              : <Text style={styles.saveText}>Add to Wardrobe</Text>}
          </Pressable>
        </ScrollView>
      </KeyboardAvoidingView>
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  content: { padding: 24, paddingBottom: 60 },
  title: { fontSize: 20, fontWeight: '700', color: PLUM, marginBottom: 12 },
  field: { marginTop: 12 },
  label: { fontWeight: '600', color: '#333', marginBottom: 6 },
  input: {
    backgroundColor: '#fff', borderWidth: 1, borderColor: '#ddd', borderRadius: 4,
    paddingHorizontal: 12, paddingVertical: 10, fontSize: 16,
  },
  notes: { minHeight: 90, textAlignVertical: 'top' },
  saveButton: {
    backgroundColor: PLUM, paddingVertical: 14, borderRadius: 4,
    alignItems: 'center', marginTop: 28,
  },
  disabled: { opacity: 0.6 },
  saveText: { color: '#fff', fontSize: 16, fontWeight: '700' },
});
