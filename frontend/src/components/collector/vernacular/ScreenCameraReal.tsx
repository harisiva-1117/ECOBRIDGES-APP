import React, { useState, useEffect } from 'react';
import {
  Camera,
  Sparkles,
  Loader2,
  CheckCircle2,
  ArrowLeft,
  Save,
} from 'lucide-react';
import { ImageUploader } from '../../../components/lots/ImageUploader';
import { AIAnalysisCard } from '../../../components/lots/AIAnalysisCard';
import { CompressedImage } from '../../../utils/imageCompressor';
import { offlineStorage } from '../../../utils/offlineStorage';
import { useAuthStore } from '../../../store/authStore';
import { lotsService } from '../../../services/lotsService';
import {
  VERNACULAR_TRANSLATIONS,
  SCRAP_CATEGORIES,
} from './vernacularTranslations';
import { VernacularLanguage, ScrapCategoryKey } from './VernacularTypes';
import { speakVernacularText, playAudioBeep } from './speechAndAudio';

interface ScreenCameraRealProps {
  language: VernacularLanguage;
  onBack: () => void;
}

export const ScreenCameraReal: React.FC<ScreenCameraRealProps> = ({ language, onBack }) => {
  const { user } = useAuthStore();

  const [images, setImages] = useState<CompressedImage[]>([]);
  const [analyzingAi, setAnalyzingAi] = useState<boolean>(false);
  const [aiResult, setAiResult] = useState<any>(null);
  const [categories, setCategories] = useState<any[]>([]);
  const [userConfirmedCategory, setUserConfirmedCategory] = useState<string>('');
  const [draftSaved, setDraftSaved] = useState<boolean>(false);
  const [saveDraftBusy, setSaveDraftBusy] = useState<boolean>(false);

  const tv = VERNACULAR_TRANSLATIONS[language];

  // Scope per-user drafts
  useEffect(() => {
    offlineStorage.setScope(user?.id);
  }, [user?.id]);

  // Load categories
  useEffect(() => {
    async function loadCategories() {
      try {
        const catList = await lotsService.getCategories();
        setCategories(catList);
        if (catList.length > 0) {
          const first = catList[0];
          setUserConfirmedCategory(first.name);
        }
      } catch (err) {
        console.warn('Failed to load categories', err);
      }
    }
    loadCategories();
  }, []);

  // Trigger AI scan on first image (real, same as CreateLotPage)
  useEffect(() => {
    if (images.length > 0 && !aiResult && !analyzingAi) {
      triggerAiScan(images[0]);
    }
  }, [images]);

  const triggerAiScan = async (primaryImg: CompressedImage) => {
    setAnalyzingAi(true);
    setAiResult(null);
    try {
      const scanResult = await lotsService.scanWithAi({
        image_base64: primaryImg.dataUrl,
        user_hints: primaryImg.originalName,
      });
      setAiResult(scanResult);
      if (scanResult.estimated_value_range) {
        // Keep the estimate visible to the collector
      }
      // Auto-match category if possible
      const matchedCat = categories.find(
        (c) =>
          c.code?.toLowerCase() === scanResult.material_category?.toLowerCase() ||
          c.name?.toLowerCase().includes(scanResult.material_category?.toLowerCase().replace(/_/g, ' '))
      );
      if (matchedCat) {
        setUserConfirmedCategory(matchedCat.name);
      }
    } catch (err: any) {
      console.warn('AI Scan non-fatal failure:', err);
    } finally {
      setAnalyzingAi(false);
    }
  };

  // Save draft per-user (same offlineStorage semantics as CreateLotPage)
  const handleSaveDraft = async () => {
    setSaveDraftBusy(true);
    try {
      const payload: any = {
        category_id: categories[0]?.id || 10,
        category_name: userConfirmedCategory || categories[0]?.name,
        condition: 'WORKING',
        quantity: 1,
        estimated_weight_kg: 2.0,
        weight_unit: 'kg',
        ai_category: aiResult?.material_category,
        ai_subcategory: aiResult?.subcategory,
        ai_confidence: aiResult?.confidence,
        estimated_min_value: aiResult?.estimated_value_range?.min_inr,
        estimated_max_value: aiResult?.estimated_value_range?.max_inr,
        estimated_value: aiResult
          ? (aiResult.estimated_value_range?.min_inr + aiResult.estimated_value_range?.max_inr) / 2
          : undefined,
        images: images.map((img, i) => ({
          image_url: img.dataUrl,
          original_filename: img.originalName,
          file_size: img.fileSize,
          mime_type: img.mimeType,
          is_primary: i === 0,
        })),
      };
      const draft = offlineStorage.saveDraft(payload);
      setDraftSaved(true);
      speakVernacularText(
        language === 'hi' ? 'ड्राफ़ट सहेजा गया' : language === 'mr' ? 'ड्राफ्ट तयार' : 'Draft saved',
        language
      );
      setTimeout(() => setDraftSaved(false), 3000);
    } catch (err: any) {
      console.warn('Draft save failed:', err);
    } finally {
      setSaveDraftBusy(false);
    }
  };

  return (
    <div className="flex flex-col h-full bg-[#fbfbf9] text-gray-800 select-none">
      {/* Header */}
      <div className="pt-3 pb-2.5 px-4 flex items-center justify-between border-b border-gray-100 bg-white shadow-xs">
        <button
          type="button"
          onClick={() => { playAudioBeep(550, 'sine', 50); onBack(); }}
          className="p-1.5 rounded-full hover:bg-gray-100 text-gray-600 transition-colors"
          aria-label="Back"
        >
          <ArrowLeft className="w-5 h-5 text-gray-700" />
        </button>
        <h2 className="text-base font-bold text-gray-800">{tv.createLotTitle}</h2>
        <div className="w-8" />
      </div>

      {/* Main Content */}
      <div className="flex-1 flex flex-col px-4 py-3 gap-4 overflow-y-auto">
        {/* Real Camera-First ImageUploader */}
        <section>
          <div className="lot-card-heading mb-2">
            <div>
              <h3 className="text-sm font-bold text-white flex items-center gap-2">
                <Camera className="w-4 h-4" /> Scan your e-waste
              </h3>
              <p className="text-[11px] text-gray-500">
                Take or upload up to 5 clear photos. Our AI will classify materials and estimate value.
              </p>
            </div>
            <div className="lot-photo-count">{images.length}/5</div>
          </div>
          <ImageUploader
            images={images}
            onImagesChange={setImages}
            onAnalyze={(img) => triggerAiScan(img)}
            analyzing={analyzingAi}
          />
        </section>

        {/* AI Status + Result */}
        <section className="rounded-2xl bg-white border border-gray-200/80 p-4">
          {!aiResult && !analyzingAi && (
            <div className="flex items-center gap-3 text-sm text-gray-500">
              <Sparkles className="w-5 h-5 text-emerald-600" />
              <span>
                {images.length > 0
                  ? 'Photo captured - running AI analysis'
                  : 'Capture or upload a photo to begin'}
              </span>
            </div>
          )}
          {analyzingAi && (
            <div className="flex items-center gap-3 text-sm text-emerald-700 font-bold">
              <Loader2 className="w-5 h-5 animate-spin" />
              <span>Analyzing your e-waste...</span>
            </div>
          )}
          {aiResult && (
            <AIAnalysisCard
              aiResult={aiResult}
              analyzing={false}
              userConfirmedCategory={userConfirmedCategory}
              onConfirmCategory={() => {}}
              onChangeCategory={() => {}}
            />
          )}
        </section>

        {/* Manual Category Selection Fallback */}
        <div>
          <p className="text-xs font-bold text-gray-400 uppercase tracking-wider mb-2">Choose a material</p>
          <div className="grid grid-cols-3 gap-2">
            {SCRAP_CATEGORIES.map((cat) => (
              <button
                key={cat.key}
                type="button"
                onClick={() => {
                  playAudioBeep(650, 'sine', 60);
                  setUserConfirmedCategory(cat.label[language]);
                }}
                className={`flex flex-col items-center p-2.5 rounded-xl border text-center transition ${
                  userConfirmedCategory === cat.label[language]
                    ? 'border-emerald-400 bg-emerald-50'
                    : 'border-gray-200 bg-white hover:border-emerald-300'
                }`}
              >
                <span className="text-sm font-bold text-gray-700">{cat.label[language]}</span>
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Bottom Actions */}
      <div className="px-4 py-3 bg-white border-t border-gray-100 flex items-center gap-3">
        <button
          type="button"
          onClick={handleSaveDraft}
          disabled={saveDraftBusy || images.length === 0}
          className="flex-1 py-3 px-4 rounded-2xl bg-gray-800 hover:bg-gray-700 text-white font-bold text-sm shadow-md transition flex items-center justify-center gap-2 disabled:opacity-50"
        >
          {saveDraftBusy ? <Loader2 className="w-4 h-4 animate-spin" /> : <Save className="w-4 h-4" />}
          {draftSaved ? 'Draft saved ✓' : 'Save draft'}
        </button>
        <button
          type="button"
          onClick={() => { playAudioBeep(650, 'sine', 60); onBack(); }}
          className="flex-1 py-3 px-4 rounded-2xl bg-emerald-600 hover:bg-emerald-500 text-white font-bold text-sm shadow-md transition flex items-center justify-center gap-2"
        >
          <CheckCircle2 className="w-4 h-4" /> Done
        </button>
      </div>
    </div>
  );
};
