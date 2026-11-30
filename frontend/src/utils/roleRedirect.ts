import { UserProfile, UserRole } from '../types';

export const getDefaultRedirect = (role: UserRole): string => {
  switch (role) {
    case 'INFORMAL_AGGREGATOR':
      return '/aggregator/dashboard';
    case 'COLLECTION_COLLECTOR':
      return '/collector/dashboard';
    case 'AUTHORIZED_RECYCLER':
      return '/recycler/dashboard';
    case 'GOVERNMENT_ADMIN':
      return '/admin/dashboard';
    default:
      return '/user/dashboard';
  }
};

export const routeUserByStatusAndRole = (user: UserProfile): string => {
  if (user.account_status === 'PENDING') return '/pending';
  if (user.account_status === 'SUSPENDED' || user.account_status === 'DEACTIVATED') return '/suspended';
  if (user.account_status === 'REJECTED') return '/rejected';
  return getDefaultRedirect(user.role);
};