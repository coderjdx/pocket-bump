import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/game_region.dart';
import '../models/trainer.dart';
import '../services/sound_service.dart';
import 'poke_theme.dart';

Future<void> showSaveTransferDialog(
  BuildContext context,
  Trainer trainer, {
  bool importOnly = false,
}) async {
  final TextEditingController importCtrl = TextEditingController();
  String? errorMsg;

  await showDialog<void>(
    context: context,
    builder: (dlgCtx) {
      return StatefulBuilder(
        builder: (dlgCtx, setDlgState) {
          final bool canExport = !importOnly && trainer.hasAnySaveData;
          return AlertDialog(
            backgroundColor: PokeColors.creamSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: PokeColors.pokeBlue, width: 1.6),
            ),
            titlePadding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            contentPadding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
            actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            title: const Row(
              children: [
                Icon(Icons.qr_code_2_rounded,
                    color: PokeColors.pokeBlueDark, size: 22),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Save Transfer & Backup",
                    style: TextStyle(
                      color: PokeColors.inkDark,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "iOS Chrome, Safari, and Home Screen apps each keep separate local storage. Copy your Save Code to back up or move progress between them.",
                    style: TextStyle(
                      color: PokeColors.inkMuted,
                      fontSize: 11.5,
                      height: 1.38,
                    ),
                  ),
                  if (canExport) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: PokeDecorations.card(
                        fill: PokeColors.cardWhite,
                        border: PokeColors.frameBorderSoft,
                        radius: 13,
                        borderWidth: 1.2,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            "EXPORT CURRENT SAVE",
                            style: TextStyle(
                              color: PokeColors.inkDark,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "${trainer.name} • ${trainer.activeRegion.displayName} • ${trainer.badges}/8 Badges • ₽${trainer.money}",
                            style: const TextStyle(
                              color: PokeColors.inkMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: () async {
                              SoundService.instance.playUiTap();
                              final code = trainer.exportSaveCode();
                              await Clipboard.setData(ClipboardData(text: code));
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      "Save Code copied! Paste it in your Home Screen app or another browser."),
                                  duration: Duration(seconds: 3),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text(
                              "Copy Save Code",
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PokeColors.pokeBlue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: PokeDecorations.card(
                      fill: PokeColors.cardWhite,
                      border: PokeColors.frameBorderSoft,
                      radius: 13,
                      borderWidth: 1.2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                "IMPORT SAVE CODE",
                                style: TextStyle(
                                  color: PokeColors.inkDark,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                final clip = await Clipboard.getData(
                                    Clipboard.kTextPlain);
                                final txt = clip?.text?.trim() ?? '';
                                if (txt.isEmpty) {
                                  setDlgState(() {
                                    errorMsg =
                                        "Clipboard is empty — copy your Save Code first.";
                                  });
                                  return;
                                }
                                setDlgState(() {
                                  importCtrl.text = txt;
                                  errorMsg = null;
                                });
                              },
                              icon: const Icon(Icons.paste_rounded, size: 14),
                              label: const Text(
                                "Paste",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: PokeColors.pokeBlueDark,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: importCtrl,
                          minLines: 2,
                          maxLines: 4,
                          style: const TextStyle(
                            color: PokeColors.inkDark,
                            fontSize: 11,
                            fontFamily: 'monospace',
                          ),
                          decoration: InputDecoration(
                            hintText: "Paste PB1:... Save Code here",
                            hintStyle: const TextStyle(
                              color: PokeColors.inkSubtle,
                              fontSize: 11,
                            ),
                            filled: true,
                            fillColor: PokeColors.panelSoft,
                            contentPadding: const EdgeInsets.all(10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                  color: PokeColors.frameBorderSoft),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                  color: PokeColors.frameBorderSoft),
                            ),
                          ),
                          onChanged: (_) {
                            if (errorMsg != null) {
                              setDlgState(() => errorMsg = null);
                            }
                          },
                        ),
                        if (errorMsg != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            errorMsg!,
                            style: const TextStyle(
                              color: PokeColors.pokeRed,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final parsed =
                                Trainer.parseSaveCode(importCtrl.text);
                            if (parsed.trainer == null) {
                              setDlgState(() {
                                errorMsg = parsed.error ??
                                    "Could not read Save Code.";
                              });
                              return;
                            }
                            final imported = parsed.trainer!;
                            final bool? confirm = await showDialog<bool>(
                              context: dlgCtx,
                              builder: (confirmCtx) => AlertDialog(
                                backgroundColor: PokeColors.creamSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(
                                      color: PokeColors.pokeBlue, width: 1.5),
                                ),
                                title: const Text(
                                  "Restore This Save?",
                                  style: TextStyle(
                                    color: PokeColors.inkDark,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 16,
                                  ),
                                ),
                                content: Text(
                                  "Trainer: ${imported.name}\n"
                                  "Region: ${imported.activeRegion.displayName}\n"
                                  "Badges: ${imported.badges}/8 • Party: ${imported.party.length}/6 • Steps: ${imported.totalSteps}\n\n"
                                  "This will replace any save currently stored in this browser/app.",
                                  style: const TextStyle(
                                    color: PokeColors.inkMuted,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(confirmCtx, false),
                                    child: const Text("Cancel"),
                                  ),
                                  ElevatedButton(
                                    onPressed: () =>
                                        Navigator.pop(confirmCtx, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: PokeColors.pokeBlue,
                                      foregroundColor: Colors.white,
                                    ),
                                    child: const Text(
                                      "Restore Save",
                                      style: TextStyle(
                                          fontWeight: FontWeight.w900),
                                    ),
                                  ),
                                ],
                              ),
                            );
                            if (confirm != true) return;
                            final ok =
                                await trainer.importFromParsedTrainer(imported);
                            if (!dlgCtx.mounted) return;
                            if (ok) {
                              Navigator.pop(dlgCtx);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        "Restored save for ${imported.name}!"),
                                    duration: const Duration(seconds: 3),
                                  ),
                                );
                              }
                            } else {
                              setDlgState(() {
                                errorMsg = "Failed to import save data.";
                              });
                            }
                          },
                          icon: const Icon(Icons.download_rounded, size: 16),
                          label: const Text(
                            "Restore Save",
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: PokeColors.pokeGreenDark,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dlgCtx),
                child: const Text(
                  "Close",
                  style: TextStyle(
                    color: PokeColors.inkMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
  importCtrl.dispose();
}
