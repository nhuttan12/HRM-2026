export const permissionLabels: Record<string, { group: string; label: string }> = {
  'Candidates.Read.All': { group: 'Hồ sơ ứng viên', label: 'Xem tất cả hồ sơ' },
  'Candidates.Create': { group: 'Hồ sơ ứng viên', label: 'Thêm hồ sơ' },
  'Candidates.Write.All': { group: 'Hồ sơ ứng viên', label: 'Sửa và xóa hồ sơ' },
  'RecruitmentBatches.Read.All': { group: 'Tuyển dụng', label: 'Xem đợt và đề xuất' },
  'RecruitmentBatches.Write.All': { group: 'Tuyển dụng', label: 'Cập nhật theo dõi tuyển dụng' },
  'Employees.Create': { group: 'Nhân viên', label: 'Tạo nhân viên khi onboard' },
  'RecruitmentBatches.Create': { group: 'Tuyển dụng', label: 'Tạo đợt và đề xuất' },
};
