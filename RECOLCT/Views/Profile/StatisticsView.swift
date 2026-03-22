import SwiftUI
import SwiftData
import Charts

struct StatisticsView: View {
    @Query private var photos: [Photo]
    @Query private var photobooks: [Photobook]
    @Query(sort: \Tag.name) private var tags: [Tag]
    @Query(sort: \Photographer.name) private var photographers: [Photographer]

    var body: some View {
        ZStack {
            RETheme.Colors.backgroundPrimary
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: RETheme.Spacing.sectionSpacing) {
                    overviewSection
                    tagDistributionSection
                    importTrendSection
                    photographerSection
                }
                .padding(.horizontal, RETheme.Spacing.contentPadding)
                .padding(.bottom, RETheme.Layout.tabBarHeight + 16)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("STATISTICS")
                    .reLabelStyle()
            }
        }
        .toolbarBackground(RETheme.Colors.backgroundPrimary, for: .navigationBar)
    }

    // MARK: - Overview

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("OVERVIEW")
                .reLabelStyle()

            HStack(spacing: 0) {
                overviewCard(value: photos.count, label: "PHOTOS")
                overviewCard(value: photobooks.count, label: "BOOKS")
                overviewCard(value: photos.filter(\.isFavorite).count + photobooks.filter(\.isFavorite).count, label: "FAVORITES")
                overviewCard(value: tags.count, label: "TAGS")
            }
        }
    }

    private func overviewCard(value: Int, label: String) -> some View {
        VStack(spacing: 4) {
            Text("\(value)")
                .font(.reTitle)
                .foregroundStyle(RETheme.Colors.textPrimary)
            Text(label)
                .font(.reLabel)
                .tracking(1)
                .foregroundStyle(RETheme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Tag Distribution

    private var tagDistributionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("TAG DISTRIBUTION")
                .reLabelStyle()

            if tagData.isEmpty {
                Text("No tagged items yet")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textTertiary)
                    .padding(.vertical, 20)
            } else {
                Chart(tagData, id: \.name) { item in
                    BarMark(
                        x: .value("Count", item.count),
                        y: .value("Tag", item.name)
                    )
                    .foregroundStyle(RETheme.Colors.accent)
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(RETheme.Colors.separator)
                        AxisValueLabel()
                            .foregroundStyle(RETheme.Colors.textTertiary)
                            .font(.reLabel)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(RETheme.Colors.textSecondary)
                            .font(.reCaption)
                    }
                }
                .frame(height: CGFloat(max(tagData.count * 32, 100)))
                .padding(.vertical, 8)
            }
        }
    }

    private var tagData: [(name: String, count: Int)] {
        tags.compactMap { tag in
            let count = tag.photos.count + tag.photobooks.count
            return count > 0 ? (name: tag.name, count: count) : nil
        }
        .sorted { $0.count > $1.count }
    }

    // MARK: - Import Trend

    private var importTrendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("IMPORT TREND")
                .reLabelStyle()

            if trendData.isEmpty {
                Text("Import items to see trends")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textTertiary)
                    .padding(.vertical, 20)
            } else {
                Chart(trendData, id: \.month) { item in
                    LineMark(
                        x: .value("Month", item.month),
                        y: .value("Count", item.count)
                    )
                    .foregroundStyle(RETheme.Colors.accent)
                    .interpolationMethod(.catmullRom)

                    AreaMark(
                        x: .value("Month", item.month),
                        y: .value("Count", item.count)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [RETheme.Colors.accent.opacity(0.3), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Month", item.month),
                        y: .value("Count", item.count)
                    )
                    .foregroundStyle(RETheme.Colors.accent)
                    .symbolSize(20)
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(RETheme.Colors.textTertiary)
                            .font(.reLabel)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(RETheme.Colors.separator)
                        AxisValueLabel()
                            .foregroundStyle(RETheme.Colors.textTertiary)
                            .font(.reLabel)
                    }
                }
                .frame(height: 200)
                .padding(.vertical, 8)
            }
        }
    }

    private var trendData: [(month: String, count: Int)] {
        let allDates = photos.map(\.importedAt) + photobooks.map(\.importedAt)
        guard !allDates.isEmpty else { return [] }

        let formatter = DateFormatter()
        formatter.dateFormat = "MMM yy"

        let grouped = Dictionary(grouping: allDates) { date in
            formatter.string(from: date)
        }

        return grouped.map { (month: $0.key, count: $0.value.count) }
            .sorted { item1, item2 in
                guard let d1 = allDates.first(where: { formatter.string(from: $0) == item1.month }),
                      let d2 = allDates.first(where: { formatter.string(from: $0) == item2.month }) else { return false }
                return d1 < d2
            }
    }

    // MARK: - Photographers

    private var photographerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PHOTOGRAPHERS")
                .reLabelStyle()

            if photographerData.isEmpty {
                Text("No photographers added yet")
                    .font(.reCaption)
                    .foregroundStyle(RETheme.Colors.textTertiary)
                    .padding(.vertical, 20)
            } else {
                Chart(photographerData, id: \.name) { item in
                    BarMark(
                        x: .value("Works", item.count),
                        y: .value("Name", item.name)
                    )
                    .foregroundStyle(RETheme.Colors.accent)
                }
                .chartXAxis {
                    AxisMarks { _ in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(RETheme.Colors.separator)
                        AxisValueLabel()
                            .foregroundStyle(RETheme.Colors.textTertiary)
                            .font(.reLabel)
                    }
                }
                .chartYAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                            .foregroundStyle(RETheme.Colors.textSecondary)
                            .font(.reCaption)
                    }
                }
                .frame(height: CGFloat(max(photographerData.count * 32, 100)))
                .padding(.vertical, 8)
            }
        }
    }

    private var photographerData: [(name: String, count: Int)] {
        photographers.compactMap { p in
            let count = p.photos.count + p.photobooks.count
            return count > 0 ? (name: p.name, count: count) : nil
        }
        .sorted { $0.count > $1.count }
    }
}
