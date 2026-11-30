import React, { useState } from 'react';
import {
  VernacularLanguage,
  ScrapCategoryKey,
} from './VernacularTypes';
import { VERNACULAR_TRANSLATIONS, SCRAP_CATEGORIES } from './vernacularTranslations';
import { speakVernacularText, playAudioBeep } from './speechAndAudio';
import {
  Mic,
  Camera,
  BatteryCharging,
  Cpu,
  Cable,
  Tv,
  Cog,
  Recycle,
  Wifi,
  WifiOff,
  Volume2,
  Sparkles,
  ClipboardList,
  TrendingUp,
  Wallet,
} from 'lucide-react';

interface ScreenHomeProps {
  language: VernacularLanguage;
  isOffline: boolean;
  onSelectCategory: (cat: ScrapCategoryKey) => void;
  onNavigateToLotCreation: () => void;
  onScanEWaste: () => void;
}

export const ScreenHome: React.FC<ScreenHomeProps> = ({
  language,
  isOffline,
  onSelectCategory,
  onNavigateToLotCreation,
  onScanEWaste,
}) => {
  const t = VERNACULAR_TRANSLATIONS[language];
  const [isListening, setIsListening] = useState(false);
  const [recognizedText, setRecognizedText] = useState<string | null>(null);
  const [voiceUnavailable, setVoiceUnavailable] = useState(false);

  // Material icon mapping matching the mockup
  const renderCategoryIcon = (key: ScrapCategoryKey) => {
    switch (key) {
      case 'battery':
        return <BatteryCharging className="w-8 h-8 text-emerald-600" />;
      case 'pcb':
        return <Cpu className="w-8 h-8 text-sky-600" />;
      case 'cable':
        return <Cable className="w-8 h-8 text-emerald-700" />;
      case 'crt':
        return <Tv className="w-8 h-8 text-indigo-600" />;
      case 'motor':
        return <Cog className="w-8 h-8 text-purple-600" />;
      case 'mix_plastic':
        return <Recycle className="w-8 h-8 text-teal-600" />;
    }
  };

  // Voice handler using the device's Web Speech Recognition (no fake results)
  const handleVoiceClick = () => {
    playAudioBeep(600, 'sine', 80);
    setIsListening(true);
    setRecognizedText(null);
    setVoiceUnavailable(false);

    const SpeechRecognitionClass =
      (window as any).SpeechRecognition || (window as any).webkitSpeechRecognition;

    if (!SpeechRecognitionClass) {
      setIsListening(false);
      setVoiceUnavailable(true);
      return;
    }

    try {
      const recognition = new SpeechRecognitionClass();
      recognition.lang = language === 'mr' ? 'mr-IN' : language === 'hi' ? 'hi-IN' : 'en-IN';
      recognition.interimResults = false;
      recognition.maxAlternatives = 1;

      recognition.onresult = (event: any) => {
        const speechResult = event.results[0][0].transcript.toLowerCase();
        setIsListening(false);
        setRecognizedText(speechResult);

        // Auto-match category
        if (speechResult.includes('battery') || speechResult.includes('बैटरी') || speechResult.includes('बॅटरी')) {
          speakVernacularText(t.detectedSpeechBattery, language);
          onSelectCategory('battery');
        } else if (speechResult.includes('pcb') || speechResult.includes('सर्किट')) {
          speakVernacularText(t.detectedSpeechPcb, language);
          onSelectCategory('pcb');
        } else if (speechResult.includes('cable') || speechResult.includes('केबल') || speechResult.includes('तार')) {
          speakVernacularText(t.detectedSpeechCable, language);
          onSelectCategory('cable');
        } else if (speechResult.includes('crt') || speechResult.includes('टीवी') || speechResult.includes('मॉनिटर')) {
          speakVernacularText(t.detectedSpeechCrt, language);
          onSelectCategory('crt');
        } else {
          speakVernacularText(t.detectedSpeechGeneric, language);
        }
      };

      recognition.onerror = () => {
        setIsListening(false);
        setVoiceUnavailable(true);
      };

      recognition.onend = () => {
        setIsListening(false);
      };

      recognition.start();
    } catch (err) {
      console.warn('Speech recognition start failed:', err);
      setIsListening(false);
      setVoiceUnavailable(true);
    }
  };

  const essentials = [
    { icon: <ClipboardList className="w-4 h-4 text-sky-600" />, value: '2', label: t.essentialsCollections },
    { icon: <TrendingUp className="w-4 h-4 text-amber-600" />, value: '1', label: t.essentialsPendingJobs },
    { icon: <Wallet className="w-4 h-4 text-emerald-600" />, value: '₹350', label: t.essentialsEarnings },
  ];

  return (
    <div className="flex flex-col h-full bg-[#fbfbf9] text-gray-800 select-none">
      {/* Slim Header: Product Name + Online/Offline Indicator */}
      <div className="pt-3 pb-2 px-4 flex items-center justify-between border-b border-gray-100 bg-white shadow-xs">
        <span className="text-[10px] font-extrabold tracking-widest text-emerald-700 uppercase">
          {t.appName}
        </span>
        <span
          className={`flex items-center gap-1.5 px-2.5 py-1 rounded-full text-[10px] font-bold ${
            isOffline
              ? 'bg-amber-50 text-amber-800 border border-amber-300'
              : 'bg-emerald-50 text-emerald-800 border border-emerald-300'
          }`}
        >
          {isOffline ? (
            <>
              <WifiOff className="w-3 h-3 text-amber-600" />
              <span>{t.offlineMode}</span>
            </>
          ) : (
            <>
              <Wifi className="w-3 h-3 text-emerald-600" />
              <span>{t.onlineMode}</span>
            </>
          )}
        </span>
      </div>

      {/* Main Voice Hub Area */}
      <div className="flex flex-col items-center justify-center px-4 pt-4 pb-1">
        {/* Pulsing Voice Circle Button */}
        <div className="relative flex items-center justify-center">
          <div
            className={`absolute w-28 h-28 rounded-full bg-emerald-200/50 transition-all ${
              isListening ? 'animate-ping duration-1000' : 'animate-pulse'
            }`}
          />
          <div className="absolute w-24 h-24 rounded-full bg-emerald-300/40" />

          <button
            type="button"
            onClick={handleVoiceClick}
            className={`relative w-20 h-20 rounded-full bg-gradient-to-tr from-emerald-600 to-teal-500 shadow-xl shadow-emerald-600/30 flex items-center justify-center text-white transition-all transform active:scale-95 hover:scale-105 border-4 border-white ${
              isListening ? 'ring-4 ring-emerald-400 scale-105' : ''
            }`}
            aria-label="Voice input"
          >
            <Mic className={`w-9 h-9 ${isListening ? 'animate-bounce' : ''}`} />
          </button>
        </div>

        {/* Instruction Label under microphone */}
        <p className="mt-2 text-sm font-semibold text-gray-700 text-center max-w-[260px] leading-snug">
          {isListening ? (
            <span className="text-emerald-700 font-bold flex items-center justify-center gap-1.5 animate-pulse">
              <Sparkles className="w-4 h-4" />
              {t.voiceListening}
            </span>
          ) : (
            t.voicePrompt
          )}
        </p>

        {recognizedText && (
          <div className="mt-2 text-xs bg-emerald-50 border border-emerald-200 text-emerald-800 px-3 py-1.5 rounded-full flex items-center gap-1.5 animate-fade-in">
            <Volume2 className="w-3.5 h-3.5 text-emerald-600 shrink-0" />
            <span>
              {t.voiceIdentified} <strong>{recognizedText}</strong>
            </span>
          </div>
        )}

        {voiceUnavailable && !isListening && (
          <div className="mt-2 text-xs bg-amber-50 border border-amber-200 text-amber-800 px-3 py-2 rounded-xl text-center leading-snug animate-fade-in">
            {t.voiceUnavailable}
          </div>
        )}

        {/* SCAN E-WASTE camera-first action */}
        <button
          type="button"
          onClick={() => {
            playAudioBeep(680, 'sine', 60);
            onScanEWaste();
          }}
          className="mt-4 w-full max-w-[280px] py-3.5 px-4 rounded-2xl bg-gradient-to-r from-sky-600 to-cyan-600 text-white font-extrabold text-sm shadow-md hover:shadow-lg shadow-sky-600/25 active:scale-98 transition-all flex items-center justify-center gap-2.5"
        >
          <Camera className="w-5 h-5" />
          <span>{t.scanEWaste}</span>
        </button>
      </div>

      {/* Today's Essentials Strip */}
      <div className="px-4 mt-3">
        <div className="flex items-center gap-2">
          <span className="text-[10px] font-extrabold tracking-widest text-gray-400 uppercase">
            {t.essentialsTitle}
          </span>
          <span className="flex-1 h-px bg-gray-200" />
        </div>
        <div className="grid grid-cols-3 gap-2 mt-1.5">
          {essentials.map((item) => (
            <div
              key={item.label}
              className="flex items-center gap-2 rounded-xl bg-white border border-gray-200/80 shadow-xs px-2.5 py-2"
            >
              {item.icon}
              <div className="leading-none">
                <div className="text-sm font-extrabold text-gray-800">{item.value}</div>
                <div className="text-[9px] text-gray-500 font-semibold mt-0.5">{item.label}</div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* OR CHOOSE MATERIAL + 6 Category Selection Grid (3 x 2) */}
      <div className="px-4 pt-4 pb-6 flex-1 overflow-hidden">
        <p className="text-[11px] font-extrabold tracking-widest text-gray-400 uppercase text-center mb-2">
          {t.orChooseMaterial}
        </p>
        <div className="grid grid-cols-3 gap-2.5">
          {SCRAP_CATEGORIES.map((cat) => {
            return (
              <button
                key={cat.key}
                type="button"
                onClick={() => {
                  playAudioBeep(650, 'sine', 60);
                  onSelectCategory(cat.key);
                  onNavigateToLotCreation();
                }}
                className="group flex flex-col items-center justify-center p-3 rounded-2xl bg-white border border-gray-200/80 shadow-xs hover:shadow-md hover:border-emerald-300 transition-all transform active:scale-95 text-center min-h-[88px]"
              >
                <div className="mb-2 transition-transform group-hover:scale-110">
                  {renderCategoryIcon(cat.key)}
                </div>
                <span className="text-xs font-semibold text-gray-700 leading-tight">
                  {cat.label[language]}
                </span>
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
};