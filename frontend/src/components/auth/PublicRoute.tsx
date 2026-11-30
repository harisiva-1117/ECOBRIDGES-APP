import React from 'react';
import { Navigate, Outlet } from 'react-router-dom';
import { useAuthStore } from '../../store/authStore';
import { routeUserByStatusAndRole } from '../../utils/roleRedirect';

export const PublicRoute: React.FC = () => {
  const { isAuthenticated, user } = useAuthStore();

  if (isAuthenticated && user) {
    return <Navigate to={routeUserByStatusAndRole(user)} replace />;
  }

  return <Outlet />;
};
