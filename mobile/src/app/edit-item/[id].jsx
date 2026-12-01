import { useCallback, useState } from 'react';
import {
  View, Text, TextInput, Pressable, ScrollView, StyleSheet, Alert,
  ActivityIndicator, KeyboardAvoidingView, Platform,
} from 'react-native';
import { useLocalSearchParams, useFocusEffect, router } from 'expo-router';
import AppHeader from '../../components/AppHeader';
import PhotoRow from '../../components/PhotoRow';
import { api } from '../../lib/api';

// Edit one wardrobe item. Loads it with GET /items/:id, then saves with
// PATCH /items/:id (the info), PUT /items/:id/tags (the tags) and
// PUT /items/:id/images (the photos).

const PLUM = '#3b2335';

// The text fields, in order. maxLength matches each column's VARCHAR size
// in schema.sql, so the database never gets a value that's too long.
const FIELDS = [
  { key: 'item_name', label: 'Name', maxLength: 100 },
  { key: 'brand', label: 'Brand', maxLength: 100 },
  { key: 'category', label: 'Category', maxLength: 50 },
  { key: 'color', label: 'Color', maxLength: 50 },
  { key: 'size', label: 'Size', maxLength: 20 },
];

export default function EditItem() {
  const { id } = useLocalSearchParams();
  const [form, setForm] = useState(null);   // the values being edited
  const [photos, setPhotos] = useState([]);  // Cloudinary URLs, first is the main photo
  const [uploading, setUploading] = useState(false);
  const [saving, setSaving] = useState(false);

  // Fill the form with the item's current values
  useFocusEffect(useCallback(() => {
    api(`/items/${id}`)
      .then((item) => {
        setPhotos(item.images);
        setForm({
          item_name: item.item_name ?? '',
          brand: item.brand ?? '',
          category: item.category ?? '',
          color: item.color ?? '',
          size: item.size ?? '',
          purchase_price: item.purchase_price != null ? item.purchase_price.toFixed(2) : '',
          notes: item.notes ?? '',
          tags: item.tags.join(', '),
        });
      })
      .catch((err) => Alert.alert('Could not load this item', err.message));
  }, [id]));

  const set = (key) => (value) => setForm((prev) => ({ ...prev, [key]: value }));

  async function save() {
    if (!form.item_name.trim()) {
      Alert.alert('Name is required', 'Give this item a name before saving.');
      return;
    }
    setSaving(true);
    try {
      const { tags, ...info } = form;
      await api(`/items/${id}`, { method: 'PATCH', body: info });
      await api(`/items/${id}/tags`, {
        method: 'PUT',
        body: { tags: tags.split(',').map((t) => t.trim()).filter(Boolean) },
      });
      await api(`/items/${id}/images`, { method: 'PUT', body: { image_urls: photos } });
      router.back();   // the detail page reloads itself when it comes back into view
    } catch (err) {
      Alert.alert('Could not save', err.message);
    } finally {
      setSaving(false);
    }
  }

  return (
    <View style={styles.screen}>
      <AppHeader showBack />

      {!form ? (
        <ActivityIndicator style={styles.loading} />
      ) : (
        <KeyboardAvoidingView
          style={styles.screen}
          behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        >
          <ScrollView contentContainerStyle={styles.content} keyboardShouldPersistTaps="handled">
            <Text style={styles.title}>Edit Item</Text>

            <PhotoRow photos={photos} onChange={setPhotos} onUploadingChange={setUploading} />

            {FIELDS.map((f) => (
              <View key={f.key} style={styles.field}>
                <Text style={styles.label}>{f.label}</Text>
                <TextInput
                  style={styles.input}
                  value={form[f.key]}
                  onChangeText={set(f.key)}
                  maxLength={f.maxLength}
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

            <Pressable
              style={[styles.saveButton, (saving || uploading) && styles.disabled]}
              onPress={save}
              disabled={saving || uploading}
            >
              {saving
                ? <ActivityIndicator color="#fff" />
                : <Text style={styles.saveText}>Save Changes</Text>}
            </Pressable>
          </ScrollView>
        </KeyboardAvoidingView>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: '#f4f4f4' },
  loading: { marginTop: 48 },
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
