//
//  PendingTaskBadge.swift
//  ProgList
//

import SwiftUI

public struct PendingTaskBadge: View {
    let pendingCount: Int
    let totalCount: Int
    var compact: Bool

    public init(pendingCount: Int, totalCount: Int = 0, compact: Bool = false) {
        self.pendingCount = pendingCount
        self.totalCount = totalCount
        self.compact = compact
    }

    public var body: some View {
        if pendingCount > 0 {
            HStack(spacing: compact ? 2 : 3) {
                Image(systemName: "clock.fill")
                    .font(.system(size: compact ? 8 : 10))
                Text("\(pendingCount)")
                    .font(.system(size: compact ? 10 : 11, weight: .bold))
            }
            .padding(.horizontal, compact ? 5 : 7)
            .padding(.vertical, compact ? 2 : 3)
            .background(Color.orange.opacity(0.16))
            .foregroundColor(.orange)
            .clipShape(Capsule())
        } else if totalCount > 0 {
            if compact {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.green.opacity(0.85))
            } else {
                HStack(spacing: 3) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold))
                    Text("Όλα έτοιμα")
                        .font(.system(size: 10, weight: .medium))
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color.green.opacity(0.1))
                .foregroundColor(.green)
                .clipShape(Capsule())
            }
        }
    }
}
