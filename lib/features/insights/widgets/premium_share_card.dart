import 'package:flutter/material.dart';
import 'package:nutrisense_ai/widgets/goal_ring.dart';
import 'package:nutrisense_ai/core/app_theme.dart';
import 'package:nutrisense_ai/utils/insight_parser.dart';
import 'dart:io';

class PremiumShareCard extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final int consumed;
  final int goal;
  final String? aiInsight;

  const PremiumShareCard({
    super.key,
    required this.name,
    this.photoUrl,
    required this.consumed,
    required this.goal,
    this.aiInsight,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (consumed / (goal > 0 ? goal : 1)) * 100;
    final sections = aiInsight != null ? InsightParser.parse(aiInsight!) : [];
    
    return Container(
      width: 400,
      height: 800,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF5F7), // Warm Shell Pink
            Color(0xFFFFFFFF),
          ],
        ),
      ),
      child: Stack(
        children: [
          // Background Decorative Elements
          Positioned(
            top: -50,
            right: -50,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.primaryColor.withOpacity(0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Header: Profile
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
                      backgroundImage: (photoUrl != null && photoUrl!.startsWith('http'))
                          ? NetworkImage(photoUrl!)
                          : (photoUrl != null && File(photoUrl!).existsSync())
                              ? FileImage(File(photoUrl!)) as ImageProvider
                              : null,
                      child: photoUrl == null ? const Icon(Icons.person, size: 28, color: AppTheme.primaryColor) : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const Text(
                            "DAILY METABOLIC WIN 💎",
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.primaryColor,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 48),

                // Main Content: Large Goal Ring
                Stack(
                  alignment: Alignment.center,
                  children: [
                    GoalRing(
                      consumed: consumed,
                      goal: goal,
                      size: 220,
                      strokeWidth: 22,
                      color: AppTheme.primaryColor,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "${progress.toInt()}%",
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textPrimary,
                            letterSpacing: -1,
                          ),
                        ),
                        Text(
                          "${consumed.toString()} / ${goal.toString()} KCAL",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textSecondary.withOpacity(0.6),
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 48),

                // AI Insight Preview (parsed like the main screen)
                if (sections.isNotEmpty)
                  ...sections.take(2).map((section) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildMiniInsightCard(section),
                  ))
                else
                  _buildMiniInsightCard(InsightSection(
                    title: "Health Consistency",
                    content: "Your nutritional synthesis today shows high biological efficiency. Continue this precision to reach your goals.",
                    emoji: "✨",
                  )),

                const Spacer(),

                // Footer: Branding
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.analytics_rounded, color: Colors.white, size: 14),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          "NutriSense AI",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.textPrimary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                       "PRECISION NUTRITION HUB",
                       style: TextStyle(color: Colors.grey, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 2),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniInsightCard(InsightSection section) {
    final bulletPoints = InsightParser.extractBulletPoints(section.content);
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(section.emoji.isNotEmpty ? section.emoji : "🧬", style: const TextStyle(fontSize: 14)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  section.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.primaryColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (bulletPoints.isNotEmpty)
            Text(
              bulletPoints.first,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
                height: 1.4,
              ),
            )
          else
            Text(
              section.content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }
}
